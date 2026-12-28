package com.kino.video_360

import android.view.Surface
import androidx.media3.exoplayer.video.spherical.ScreenMotion
import kotlin.test.assertEquals
import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class PlaybackIntentTest {
    @Test fun finishedViewStaysStopped() {
        val playback = PlaybackIntent().apply { requested = true }
        playback.onEnded()
        playback.active = false
        playback.active = true
        assertFalse(playback.shouldPlay)
        assertTrue(playback.ended)
    }

    @Test fun viewsResumeIndependently() {
        val first = PlaybackIntent().apply { requested = true }
        val second = PlaybackIntent()
        repeat(10) {
            first.active = false
            second.active = false
            assertFalse(first.shouldPlay)
            assertFalse(second.shouldPlay)
            second.active = true
            first.active = true
            assertTrue(first.shouldPlay)
            assertFalse(second.shouldPlay)
        }
        first.active = false
        second.active = false
        first.requested = false
        second.requested = true
        assertFalse(second.shouldPlay)
        first.active = true
        second.active = true
        assertFalse(first.shouldPlay)
        assertTrue(second.shouldPlay)
    }

    @Test fun motionFollowsScreenRotationWithoutMovingTheCameraOnSwitch() {
        val motion = ScreenMotion()
        val still = floatArrayOf(1f, 0f, 0f, 0f, 1f, 0f, 0f, 0f, 1f)
        val turn = floatArrayOf(0.8660254f, 0f, -0.5f, 0f, 1f, 0f, 0.5f, 0f, 0.8660254f)
        val tilt = floatArrayOf(1f, 0f, 0f, 0f, 0.8660254f, 0.5f, 0f, -0.5f, 0.8660254f)
        fun check(rotation: Int, x: Float, y: Float) {
            motion.update(still, rotation)
            assertEquals(0f, motion.dx)
            assertEquals(0f, motion.dy)
            motion.update(turn, rotation)
            assertEquals(x, motion.dx, 0.001f)
            assertEquals(y, motion.dy, 0.001f)
            motion.update(still, rotation)
            motion.update(tilt, rotation)
            assertEquals(-y, motion.dx, 0.001f)
            assertEquals(x, motion.dy, 0.001f)
        }
        check(Surface.ROTATION_0, 30f, 0f)
        // A turn toward the device's right edge points up in left-rotated
        // landscape and down in right-rotated landscape.
        check(Surface.ROTATION_90, 0f, -30f)
        check(Surface.ROTATION_270, 0f, 30f)
        check(Surface.ROTATION_180, -30f, 0f)
        motion.reset()
        check(Surface.ROTATION_180, -30f, 0f)
    }
}
