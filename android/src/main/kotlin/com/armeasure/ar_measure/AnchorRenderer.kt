package com.armeasure.ar_measure

import android.opengl.GLES20
import android.opengl.Matrix
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer

/**
 * Draws a small dot at each placed anchor and connecting line segments
 * between them, directly inside the AR scene.
 *
 * This runs natively (rather than as a Flutter-side 2D overlay) so that
 * [ArMeasureNativeView.captureFrame] can snapshot the composited scene
 * without needing to replicate ARCore's camera projection math in Dart —
 * see the architecture note in `measurement_export.dart`. The live
 * numeric readout is still owned by Dart (`ArMeasureOverlay`); this
 * renderer only draws the geometry.
 */
class AnchorRenderer {
    private var program = 0
    private var positionAttrib = 0
    private var colorUniform = 0
    private var pointSizeUniform = 0

    fun createOnGlThread() {
        val vertexShader = compile(GLES20.GL_VERTEX_SHADER, VERTEX_SHADER)
        val fragmentShader = compile(GLES20.GL_FRAGMENT_SHADER, FRAGMENT_SHADER)
        program = GLES20.glCreateProgram()
        GLES20.glAttachShader(program, vertexShader)
        GLES20.glAttachShader(program, fragmentShader)
        GLES20.glLinkProgram(program)

        positionAttrib = GLES20.glGetAttribLocation(program, "a_Position")
        colorUniform = GLES20.glGetUniformLocation(program, "u_Color")
        pointSizeUniform = GLES20.glGetUniformLocation(program, "u_PointSize")
    }

    /**
     * @param worldPoints anchor positions as `[x, y, z]` triples, in AR
     *   world space, in placement order.
     * @param closed when true and there are >= 3 points, connects the last
     *   point back to the first (used for polygon/room-scan mode).
     */
    fun draw(
        worldPoints: List<FloatArray>,
        viewMatrix: FloatArray,
        projectionMatrix: FloatArray,
        closed: Boolean,
    ) {
        if (worldPoints.isEmpty() || program == 0) return

        val viewProjection = FloatArray(16)
        Matrix.multiplyMM(viewProjection, 0, projectionMatrix, 0, viewMatrix, 0)

        val ndc = FloatArray(worldPoints.size * 3)
        val clip = FloatArray(4)
        for (i in worldPoints.indices) {
            val p = worldPoints[i]
            Matrix.multiplyMV(clip, 0, viewProjection, 0, floatArrayOf(p[0], p[1], p[2], 1f), 0)
            val w = if (clip[3] == 0f) 1f else clip[3]
            ndc[i * 3] = clip[0] / w
            ndc[i * 3 + 1] = clip[1] / w
            ndc[i * 3 + 2] = clip[2] / w
        }
        val buffer = directFloatBuffer(ndc)

        GLES20.glUseProgram(program)
        GLES20.glEnableVertexAttribArray(positionAttrib)
        buffer.position(0)
        GLES20.glVertexAttribPointer(positionAttrib, 3, GLES20.GL_FLOAT, false, 0, buffer)

        if (worldPoints.size >= 2) {
            GLES20.glUniform4f(colorUniform, 0.2f, 0.85f, 0.4f, 1f)
            GLES20.glUniform1f(pointSizeUniform, 1f)
            GLES20.glLineWidth(6f)
            val mode = if (closed && worldPoints.size >= 3) GLES20.GL_LINE_LOOP else GLES20.GL_LINE_STRIP
            GLES20.glDrawArrays(mode, 0, worldPoints.size)
        }

        GLES20.glUniform4f(colorUniform, 1f, 1f, 1f, 1f)
        GLES20.glUniform1f(pointSizeUniform, 24f)
        GLES20.glDrawArrays(GLES20.GL_POINTS, 0, worldPoints.size)

        GLES20.glDisableVertexAttribArray(positionAttrib)
    }

    private fun directFloatBuffer(data: FloatArray): FloatBuffer {
        return ByteBuffer.allocateDirect(data.size * 4)
            .order(ByteOrder.nativeOrder())
            .asFloatBuffer()
            .apply {
                put(data)
                position(0)
            }
    }

    private fun compile(type: Int, code: String): Int {
        val shader = GLES20.glCreateShader(type)
        GLES20.glShaderSource(shader, code)
        GLES20.glCompileShader(shader)
        return shader
    }

    private companion object {
        const val VERTEX_SHADER = """
            attribute vec4 a_Position;
            uniform float u_PointSize;
            void main() {
              gl_Position = vec4(a_Position.xyz, 1.0);
              gl_PointSize = u_PointSize;
            }
        """
        const val FRAGMENT_SHADER = """
            precision mediump float;
            uniform vec4 u_Color;
            void main() {
              gl_FragColor = u_Color;
            }
        """
    }
}
