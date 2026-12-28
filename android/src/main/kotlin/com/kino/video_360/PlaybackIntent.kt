package com.kino.video_360

// Buffering is still a play request, even when Player.isPlaying is false.
internal class PlaybackIntent {
    var active = true
    var requested = false
    var ended = false

    fun onEnded() {
        requested = false
        ended = true
    }

    val shouldPlay get() = active && requested
}
