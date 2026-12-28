package com.kino.video_360.player

import android.content.Context
import android.os.Build
import androidx.media3.common.Player
import androidx.media3.exoplayer.DefaultRenderersFactory
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView

internal fun createPlayer(context: Context): ExoPlayer {
    val renderers = DefaultRenderersFactory(context)
    // The emulator's virtual codecs can post callbacks after their handler exits.
    // Keep Media3's default asynchronous queueing on physical devices.
    if (Build.HARDWARE == "ranchu" || Build.HARDWARE == "goldfish") {
        renderers.forceDisableMediaCodecAsynchronousQueueing()
    }
    return ExoPlayer.Builder(context, renderers).build()
}

internal fun ExoPlayer.releaseFrom(view: PlayerView, listener: Player.Listener) {
    removeListener(listener)
    try {
        // Stop the decoder while its output surface is still valid.
        stop()
        clearMediaItems()
        view.player = null
    } finally {
        release()
        view.onPause()
    }
}
