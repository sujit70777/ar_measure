package com.armeasure.ar_measure

import android.app.Activity
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import com.google.ar.core.ArCoreApk
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

/** The Flutter plugin entry point: registers the global capability-check
 * method channel and the [ArMeasureViewFactory] platform view. */
class ArMeasurePlugin : FlutterPlugin, ActivityAware, MethodCallHandler {
    private lateinit var channel: MethodChannel
    private var applicationContext: Context? = null
    private var activity: Activity? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        applicationContext = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "ar_measure")
        channel.setMethodCallHandler(this)

        binding.platformViewRegistry.registerViewFactory(
            "plugins.ar_measure/ar_view",
            ArMeasureViewFactory(binding.binaryMessenger) { activity },
        )
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "isSupported" -> {
                val context = applicationContext
                if (context == null) {
                    result.success(false)
                } else {
                    checkArCoreAvailability(context, result)
                }
            }
            "getPlatformVersion" -> result.success("Android ${Build.VERSION.RELEASE}")
            else -> result.notImplemented()
        }
    }

    /**
     * ARCore's availability check can return a transient "still checking"
     * state (e.g. while it verifies Play Store connectivity); poll briefly
     * before answering rather than reporting a false negative.
     */
    private fun checkArCoreAvailability(context: Context, result: Result, retriesLeft: Int = 5) {
        val availability = ArCoreApk.getInstance().checkAvailability(context)
        if (availability.isTransient && retriesLeft > 0) {
            Handler(Looper.getMainLooper()).postDelayed(
                { checkArCoreAvailability(context, result, retriesLeft - 1) },
                200,
            )
        } else {
            result.success(availability.isSupported)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        applicationContext = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }
}
