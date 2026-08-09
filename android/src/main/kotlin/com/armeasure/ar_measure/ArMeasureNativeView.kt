package com.armeasure.ar_measure

import android.app.Activity
import android.content.Context
import android.graphics.Bitmap
import android.opengl.GLES20
import android.opengl.GLSurfaceView
import android.os.Handler
import android.os.Looper
import android.view.Surface
import android.view.WindowManager
import com.google.ar.core.Config
import com.google.ar.core.Frame
import com.google.ar.core.HitResult
import com.google.ar.core.Plane
import com.google.ar.core.Point
import com.google.ar.core.Session
import com.google.ar.core.TrackingFailureReason
import com.google.ar.core.TrackingState
import com.google.ar.core.exceptions.CameraNotAvailableException
import com.google.ar.core.exceptions.UnavailableApkTooOldException
import com.google.ar.core.exceptions.UnavailableArcoreNotInstalledException
import com.google.ar.core.exceptions.UnavailableDeviceNotCompatibleException
import com.google.ar.core.exceptions.UnavailableSdkTooOldException
import com.google.ar.core.exceptions.UnavailableUserDeclinedInstallationException
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.platform.PlatformView
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10
import io.flutter.plugin.common.BinaryMessenger

/**
 * One AR world-tracking session, rendered into a [GLSurfaceView] and
 * driven by method/event channels namespaced with this view's id (see
 * `ar_measure_controller.dart`).
 */
internal class ArMeasureNativeView(
    private val context: Context,
    messenger: BinaryMessenger,
    viewId: Int,
    private val creationParams: Map<*, *>?,
    private val activityProvider: () -> Activity?,
) : PlatformView, GLSurfaceView.Renderer, MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val glView: GLSurfaceView = GLSurfaceView(context)
    private val backgroundRenderer = BackgroundRenderer()
    private val anchorRenderer = AnchorRenderer()
    private val mainHandler = Handler(Looper.getMainLooper())

    private val methodChannel = MethodChannel(messenger, "plugins.ar_measure/view_$viewId")
    private val eventChannel = EventChannel(messenger, "plugins.ar_measure/events_$viewId")
    private var eventSink: EventChannel.EventSink? = null

    private var session: Session? = null
    private var installRequested = false
    private var viewportWidth = 1
    private var viewportHeight = 1

    private val anchors = ConcurrentHashMap<String, com.google.ar.core.Anchor>()
    private val anchorOrder = mutableListOf<String>()
    @Volatile private var polygonMode = false
    @Volatile private var planeSnappingEnabled = true

    @Volatile private var latestFrame: Frame? = null
    private var lastSentTrackingState: String? = null
    private var frameCounter = 0
    @Volatile private var pendingCapture: MethodChannel.Result? = null

    init {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(this)

        glView.setEGLContextClientVersion(2)
        glView.setEGLConfigChooser(8, 8, 8, 8, 16, 0)
        glView.setRenderer(this)
        glView.renderMode = GLSurfaceView.RENDERMODE_CONTINUOUSLY
        glView.preserveEGLContextOnPause = true

        applyConfig(creationParams)
    }

    override fun getView(): android.view.View = glView

    override fun dispose() {
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        glView.onPause()
        anchors.values.forEach { it.detach() }
        anchors.clear()
        session?.close()
        session = null
    }

    // region MethodChannel

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startSession" -> {
                applyConfig(call.arguments as? Map<*, *>)
                ensureSession()
                result.success(null)
            }
            "pauseSession" -> {
                glView.queueEvent {
                    session?.pause()
                }
                result.success(null)
            }
            "resumeSession" -> {
                glView.queueEvent {
                    try {
                        session?.resume()
                    } catch (e: CameraNotAvailableException) {
                        sendError("Camera not available: ${e.message}")
                    }
                }
                result.success(null)
            }
            "placeAnchor" -> {
                val x = (call.argument<Any>("x") as? Number)?.toFloat()
                val y = (call.argument<Any>("y") as? Number)?.toFloat()
                val density = context.resources.displayMetrics.density
                glView.queueEvent {
                    val screenX = x?.let { it * density } ?: (viewportWidth / 2f)
                    val screenY = y?.let { it * density } ?: (viewportHeight / 2f)
                    val hit = resolveHitTest(screenX, screenY)
                    val payload = hit?.let { (hitResult, hitType) -> createAnchorResult(hitResult, hitType) }
                    mainHandler.post { result.success(payload) }
                }
            }
            "removeAnchor" -> {
                val id = call.argument<String>("id")
                glView.queueEvent {
                    if (id != null) {
                        anchors.remove(id)?.detach()
                        anchorOrder.remove(id)
                    }
                    mainHandler.post { result.success(null) }
                }
            }
            "reset" -> {
                glView.queueEvent {
                    anchors.values.forEach { it.detach() }
                    anchors.clear()
                    anchorOrder.clear()
                    mainHandler.post { result.success(null) }
                }
            }
            "setPlaneSnappingEnabled" -> {
                planeSnappingEnabled = call.argument<Boolean>("enabled") ?: true
                result.success(null)
            }
            "captureFrame" -> {
                pendingCapture = result
            }
            else -> result.notImplemented()
        }
    }

    private fun applyConfig(params: Map<*, *>?) {
        if (params == null) return
        polygonMode = (params["mode"] as? String) == "polygon"
        planeSnappingEnabled = params["planeSnappingEnabled"] as? Boolean ?: true
    }

    // endregion

    // region EventChannel

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    private fun sendError(message: String) {
        mainHandler.post { eventSink?.success(mapOf("type" to "error", "message" to message)) }
    }

    // endregion

    // region ARCore session lifecycle

    private fun ensureSession() {
        if (session != null) return
        glView.queueEvent {
            try {
                val activity = activityProvider()
                if (activity != null) {
                    val availability = com.google.ar.core.ArCoreApk.getInstance()
                        .requestInstall(activity, !installRequested)
                    if (availability == com.google.ar.core.ArCoreApk.InstallStatus.INSTALL_REQUESTED) {
                        installRequested = true
                        sendError("Google Play Services for AR install requested; retry after install completes.")
                        return@queueEvent
                    }
                }
                val newSession = Session(context)
                val config = Config(newSession).apply {
                    planeFindingMode = Config.PlaneFindingMode.HORIZONTAL_AND_VERTICAL
                    focusMode = Config.FocusMode.AUTO
                    updateMode = Config.UpdateMode.LATEST_CAMERA_IMAGE
                    if (newSession.isDepthModeSupported(Config.DepthMode.AUTOMATIC)) {
                        depthMode = Config.DepthMode.AUTOMATIC
                    }
                }
                newSession.configure(config)
                newSession.setDisplayGeometry(currentDisplayRotation(), viewportWidth, viewportHeight)
                newSession.resume()
                session = newSession
            } catch (e: UnavailableArcoreNotInstalledException) {
                sendError("ARCore is not installed: ${e.message}")
            } catch (e: UnavailableApkTooOldException) {
                sendError("ARCore needs to be updated: ${e.message}")
            } catch (e: UnavailableSdkTooOldException) {
                sendError("This app needs to be updated to support ARCore: ${e.message}")
            } catch (e: UnavailableDeviceNotCompatibleException) {
                sendError("This device does not support ARCore: ${e.message}")
            } catch (e: UnavailableUserDeclinedInstallationException) {
                sendError("ARCore installation was declined: ${e.message}")
            } catch (e: CameraNotAvailableException) {
                sendError("Camera not available: ${e.message}")
            } catch (e: SecurityException) {
                sendError("Camera permission not granted.")
            }
        }
    }

    private fun currentDisplayRotation(): Int {
        val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
        @Suppress("DEPRECATION")
        return windowManager?.defaultDisplay?.rotation ?: Surface.ROTATION_0
    }

    // endregion

    // region GLSurfaceView.Renderer

    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        GLES20.glClearColor(0f, 0f, 0f, 1f)
        backgroundRenderer.createOnGlThread()
        anchorRenderer.createOnGlThread()
    }

    override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
        viewportWidth = width
        viewportHeight = height
        GLES20.glViewport(0, 0, width, height)
        session?.setDisplayGeometry(currentDisplayRotation(), width, height)
    }

    override fun onDrawFrame(gl: GL10?) {
        GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT or GLES20.GL_DEPTH_BUFFER_BIT)

        val activeSession = session ?: return
        activeSession.setCameraTextureName(backgroundRenderer.textureId)

        val frame: Frame
        try {
            frame = activeSession.update()
        } catch (e: CameraNotAvailableException) {
            sendError("Camera not available: ${e.message}")
            return
        }
        latestFrame = frame
        backgroundRenderer.updateTexCoords(frame)
        backgroundRenderer.draw()

        val camera = frame.camera
        reportTrackingState(camera)

        if (camera.trackingState == TrackingState.TRACKING) {
            val viewMatrix = FloatArray(16)
            val projectionMatrix = FloatArray(16)
            camera.getViewMatrix(viewMatrix, 0)
            camera.getProjectionMatrix(projectionMatrix, 0, 0.05f, 100f)

            val points = anchorOrder.mapNotNull { id ->
                anchors[id]?.takeIf { it.trackingState == TrackingState.TRACKING }?.let { anchor ->
                    val t = FloatArray(3)
                    anchor.pose.getTranslation(t, 0)
                    t
                }
            }
            anchorRenderer.draw(points, viewMatrix, projectionMatrix, polygonMode)
        }

        frameCounter++
        if (frameCounter % 3 == 0) {
            reportReticle(frame, camera)
        }

        pendingCapture?.let { result ->
            pendingCapture = null
            captureFramebuffer(result)
        }
    }

    // endregion

    private fun reportTrackingState(camera: com.google.ar.core.Camera) {
        val state = when (camera.trackingState) {
            TrackingState.TRACKING -> "normal"
            TrackingState.PAUSED -> {
                if (camera.trackingFailureReason == TrackingFailureReason.NONE) "notAvailable" else "limited"
            }
            TrackingState.STOPPED -> "notAvailable"
        }
        if (state != lastSentTrackingState) {
            lastSentTrackingState = state
            mainHandler.post { eventSink?.success(mapOf("type" to "trackingState", "state" to state)) }
        }
    }

    private fun reportReticle(frame: Frame, camera: com.google.ar.core.Camera) {
        val trackingState = lastSentTrackingState ?: "notAvailable"
        val hit = if (camera.trackingState == TrackingState.TRACKING) {
            resolveHitTest(viewportWidth / 2f, viewportHeight / 2f)
        } else {
            null
        }
        val payload = mutableMapOf<String, Any?>("type" to "reticle", "trackingState" to trackingState)
        if (hit != null) {
            val translation = FloatArray(3)
            hit.first.hitPose.getTranslation(translation, 0)
            payload["x"] = translation[0].toDouble()
            payload["y"] = translation[1].toDouble()
            payload["z"] = translation[2].toDouble()
            payload["hitType"] = hit.second
        } else {
            payload["hitType"] = "none"
        }
        mainHandler.post { eventSink?.success(payload) }
    }

    /**
     * Hit-tests at [x]/[y] (in surface pixels). This never creates an
     * anchor itself — the reticle just peeks at the result each frame,
     * while [placeAnchor][onMethodCall] additionally calls
     * `createAnchor()` on the returned [HitResult] via
     * [createAnchorResult].
     *
     * When [planeSnappingEnabled] is true, a hit inside a detected plane's
     * polygon is always preferred; otherwise the closest valid hit (plane
     * or raw feature point, in ARCore's distance-sorted order) is used.
     */
    private fun resolveHitTest(x: Float, y: Float): Pair<HitResult, String>? {
        val frame = latestFrame ?: return null
        if (frame.camera.trackingState != TrackingState.TRACKING) return null
        val hits = frame.hitTest(x, y)

        fun typeOf(hit: HitResult): String? {
            val trackable = hit.trackable
            return when {
                trackable is Plane && trackable.isPoseInPolygon(hit.hitPose) -> "plane"
                trackable is Point && trackable.orientationMode == Point.OrientationMode.ESTIMATED_SURFACE_NORMAL ->
                    "featurePoint"
                else -> null
            }
        }

        if (planeSnappingEnabled) {
            val planeHit = hits.firstOrNull { typeOf(it) == "plane" }
            if (planeHit != null) return planeHit to "plane"
        }
        return hits.firstNotNullOfOrNull { hit -> typeOf(hit)?.let { hit to it } }
    }

    private fun createAnchorResult(hit: HitResult, hitType: String): Map<String, Any> {
        val anchor = hit.createAnchor()
        val id = UUID.randomUUID().toString()
        anchors[id] = anchor
        anchorOrder.add(id)
        val t = FloatArray(3)
        anchor.pose.getTranslation(t, 0)
        return mapOf(
            "id" to id,
            "x" to t[0].toDouble(),
            "y" to t[1].toDouble(),
            "z" to t[2].toDouble(),
            "hitType" to hitType,
        )
    }

    private fun captureFramebuffer(result: MethodChannel.Result) {
        try {
            val width = viewportWidth
            val height = viewportHeight
            val buffer = ByteBuffer.allocateDirect(width * height * 4)
            GLES20.glReadPixels(0, 0, width, height, GLES20.GL_RGBA, GLES20.GL_UNSIGNED_BYTE, buffer)

            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
            buffer.rewind()
            bitmap.copyPixelsFromBuffer(buffer)

            // GL's row order is bottom-to-top; flip to a normal top-to-bottom image.
            val matrix = android.graphics.Matrix().apply { postScale(1f, -1f) }
            val flipped = Bitmap.createBitmap(bitmap, 0, 0, width, height, matrix, false)

            val output = ByteArrayOutputStream()
            flipped.compress(Bitmap.CompressFormat.PNG, 100, output)
            val bytes = output.toByteArray()
            bitmap.recycle()
            flipped.recycle()
            mainHandler.post { result.success(bytes) }
        } catch (e: Exception) {
            mainHandler.post { result.error("capture_failed", e.message, null) }
        }
    }
}
