package com.kino.video_360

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
}
