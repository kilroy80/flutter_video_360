// SceneRenderer is package-private in the pinned Media3 version. Keep this
// adapter in its package so projection metadata and camera motion stay intact.
package androidx.media3.exoplayer.video.spherical

import android.content.Context
import android.graphics.SurfaceTexture
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.opengl.GLES20
import android.opengl.GLSurfaceView
import android.opengl.Matrix
import android.view.MotionEvent
import android.view.Surface
import androidx.media3.common.C
import androidx.media3.exoplayer.ExoPlayer
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10
import kotlin.math.*

internal class LevelSphereView(context: Context) : GLSurfaceView(context),
    GLSurfaceView.Renderer, SensorEventListener {
    private val scene = SceneRenderer()
    private val sensors = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val rotation = sensors.getDefaultSensor(Sensor.TYPE_GAME_ROTATION_VECTOR)
        ?: sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
    private val attitude = FloatArray(9)
    private val projection = FloatArray(16)
    private val transform = FloatArray(16)
    private var player: ExoPlayer? = null
    private var texture: SurfaceTexture? = null
    private var output: Surface? = null
    private val motion = ScreenMotion()
    private var lastX = 0f
    private var lastY = 0f
    @Volatile private var yaw = 0f
    @Volatile private var pitch = 0f

    init {
        scene.setDefaultStereoMode(C.STEREO_MODE_STEREO_MESH)
        setEGLContextClientVersion(2)
        preserveEGLContextOnPause = true
        setRenderer(this)
    }

    private var active = true

    fun setActive(value: Boolean) {
        active = value
        if (active && player != null) {
            onResume()
            if (isAttachedToWindow) startTracking()
        } else {
            stopTracking()
            onPause()
        }
    }

    fun bind(value: ExoPlayer) {
        player = value
        value.setVideoFrameMetadataListener(scene)
        value.setCameraMotionListener(scene)
        value.setVideoSurface(output)
        setActive(active)
    }

    fun unbind() {
        stopTracking()
        player?.clearVideoSurface()
        player = null
        onPause()
    }

    private var useSensor = true

    fun setUseSensor(enabled: Boolean) {
        if (useSensor == enabled) return
        useSensor = enabled
        if (enabled) startTracking() else stopTracking()
    }

    private fun startTracking() {
        if (!useSensor || !active || player == null || !isAttachedToWindow) return
        rotation?.let { sensors.registerListener(this, it, SensorManager.SENSOR_DELAY_GAME) }
    }

    private fun stopTracking() {
        sensors.unregisterListener(this)
        motion.reset()
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        if (active && player != null) startTracking()
    }

    override fun onDetachedFromWindow() {
        stopTracking()
        player?.clearVideoSurface()
        super.onDetachedFromWindow()
        output?.release()
        texture?.release()
        output = null
        texture = null
    }

    override fun onSurfaceCreated(gl: GL10, config: EGLConfig) {
        val next = scene.init()
        post {
            if (!isAttachedToWindow) {
                next.release()
                return@post
            }
            val surface = Surface(next)
            player?.setVideoSurface(surface)
            output?.release()
            texture?.release()
            output = surface
            texture = next
        }
    }

    override fun onSurfaceChanged(gl: GL10, width: Int, height: Int) {
        GLES20.glViewport(0, 0, width, height)
        val aspect = width.toFloat() / height.coerceAtLeast(1)
        val fov = if (aspect > 1f) 2f * atan(1f / aspect) * DEGREES else 90f
        Matrix.perspectiveM(projection, 0, fov, aspect, 0.1f, 100f)
    }

    override fun onDrawFrame(gl: GL10) {
        projection.copyInto(transform)
        Matrix.rotateM(transform, 0, pitch, 1f, 0f, 0f)
        Matrix.rotateM(transform, 0, yaw, 0f, 1f, 0f)
        scene.drawFrame(transform, false)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    override fun onSensorChanged(event: SensorEvent) {
        if (!useSensor || !active || player == null || !isAttachedToWindow) return
        SensorManager.getRotationMatrixFromVector(attitude, event.values)
        motion.update(attitude, display?.rotation ?: return)
        move(motion.dx, motion.dy)
    }

    private fun move(dx: Float, dy: Float) {
        yaw = (yaw + dx) % 360f
        pitch = (pitch + dy).coerceIn(-89f, 89f)
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_MOVE) {
            val scale = 90f / max(width, height).coerceAtLeast(1)
            move((lastX - event.x) * scale, (lastY - event.y) * scale)
        }
        val i = if (event.actionMasked == MotionEvent.ACTION_POINTER_UP && event.actionIndex == 0) 1 else 0
        lastX = event.getX(i)
        lastY = event.getY(i)
        return true
    }

    private companion object {
        const val DEGREES = 57.29578f
    }
}

// The rotation vector uses the device's natural axes even when the UI is
// locked. Project the new viewing direction into the previous device frame,
// then rotate only that change into screen coordinates. Ignore camera roll.
internal class ScreenMotion {
    private val previous = FloatArray(9)
    private var lastRotation = -1
    var dx = 0f
        private set
    var dy = 0f
        private set

    fun reset() {
        lastRotation = -1
    }

    fun update(matrix: FloatArray, rotation: Int) {
        if (rotation != lastRotation) {
            // Rebase without changing the camera or any accumulated drag.
            dx = 0f
            dy = 0f
            lastRotation = rotation
        } else {
            val forward = dot(matrix, 2)
            val x = Math.toDegrees(atan2(-dot(matrix, 0), forward).toDouble()).toFloat()
            val y = Math.toDegrees(atan2(dot(matrix, 1), forward).toDouble()).toFloat()
            // move() uses right/down, unlike the sensor's right/up axes.
            // At ROTATION_90 the device's right edge is the top of the UI.
            when (rotation) {
                Surface.ROTATION_90 -> { dx = y; dy = -x }
                Surface.ROTATION_180 -> { dx = -x; dy = -y }
                Surface.ROTATION_270 -> { dx = -y; dy = x }
                else -> { dx = x; dy = y }
            }
        }
        matrix.copyInto(previous)
    }

    private fun dot(matrix: FloatArray, axis: Int) =
        previous[axis] * matrix[2] +
            previous[axis + 3] * matrix[5] +
            previous[axis + 6] * matrix[8]
}
