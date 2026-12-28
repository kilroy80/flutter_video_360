package com.kino.video_360

import android.content.Context
import android.net.Uri
import android.util.AttributeSet
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.util.Util
import androidx.media3.datasource.DataSource
import androidx.media3.datasource.DefaultDataSource
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.dash.DashMediaSource
import androidx.media3.exoplayer.dash.DefaultDashChunkSource
import androidx.media3.exoplayer.hls.HlsMediaSource
import androidx.media3.exoplayer.smoothstreaming.DefaultSsChunkSource
import androidx.media3.exoplayer.smoothstreaming.SsMediaSource
import androidx.media3.exoplayer.source.MediaSource
import androidx.media3.exoplayer.source.ProgressiveMediaSource
import androidx.media3.exoplayer.upstream.DefaultBandwidthMeter
import androidx.media3.exoplayer.video.spherical.SphericalGLSurfaceView
import androidx.media3.ui.PlayerView
import com.kino.video_360.player.createPlayer
import com.kino.video_360.player.releaseFrom

class Video360UIView : FrameLayout, Player.Listener {

    var onChange: (() -> Unit)? = null

    override fun onEvents(player: Player, events: Player.Events) {
        onChange?.invoke()
    }

    private lateinit var vrPlayer: PlayerView
    private var player: ExoPlayer? = null
    private var videoUrl = ""
    private var isAutoPlay = false
    private var isRepeat = false

    private lateinit var bandwidthMeter: DefaultBandwidthMeter

    constructor(context: Context) : super(context) {
        init()
    }

    constructor(context: Context, attrs: AttributeSet) : super(context, attrs) {
        init()
    }

    constructor(context: Context, attrs: AttributeSet, defStyleAttr: Int)
            : super(context, attrs, defStyleAttr) {
        init()
    }

    private fun init() {
        val layout = ViewGroup.LayoutParams(
                LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT
        )
        layoutParams = layout

        inflate(context, R.layout.view_vr, this)

        vrPlayer = findViewById(R.id.vr_player)

        (vrPlayer.videoSurfaceView as SphericalGLSurfaceView)
                .setDefaultStereoMode(C.STEREO_MODE_STEREO_MESH)
        vrPlayer.useController = false
//        vrPlayer.resizeMode = AspectRatioFrameLayout.RESIZE_MODE_FIT

        bandwidthMeter = DefaultBandwidthMeter.Builder(context)
                .build()
    }

    private fun buildDataSourceFactory(context: Context, cookieValue: String): DataSource.Factory {
        val defaultHttpFactory = DefaultHttpDataSource.Factory()
                defaultHttpFactory.setUserAgent(Util.getUserAgent(context, "kino_video_360"))
                defaultHttpFactory.setTransferListener(bandwidthMeter)
                defaultHttpFactory.setDefaultRequestProperties(mapOf("Cookie" to cookieValue))

        return DefaultDataSource.Factory(context, defaultHttpFactory)
    }

    private fun buildMediaSource(url: String, dataFactory: DataSource.Factory): MediaSource? {
        val uri = Uri.parse(url)
        val mediaItem = MediaItem.fromUri(uri)
        when (Util.inferContentType(uri)) {
            C.CONTENT_TYPE_DASH -> {
                val dashChunkSourceFactory = DefaultDashChunkSource.Factory(dataFactory)
                return DashMediaSource.Factory(dashChunkSourceFactory, null)
                        .createMediaSource(mediaItem)
            }
            C.CONTENT_TYPE_SS -> {
                val ssChunkSourceFactory = DefaultSsChunkSource.Factory(dataFactory)
                return SsMediaSource.Factory(ssChunkSourceFactory, null)
                        .createMediaSource(mediaItem)
            }
            C.CONTENT_TYPE_HLS -> {
                return HlsMediaSource.Factory(dataFactory).createMediaSource(mediaItem)
            }
            C.CONTENT_TYPE_OTHER -> {
                return ProgressiveMediaSource.Factory(dataFactory).createMediaSource(mediaItem)
            }
            else -> {
                return null
            }
        }
    }

    fun setupData(url: String, autoPlay: Boolean, repeat: Boolean) {
        videoUrl = url
        isAutoPlay = autoPlay
        isRepeat = repeat
    }

    fun initializePlayer(url: String, autoPlay: Boolean, repeat: Boolean) {
        setupData(url, autoPlay, repeat)
        val source = if (url.isBlank()) null else
            buildMediaSource(url, buildDataSourceFactory(context, ""))
        if (source == null) {
            releasePlayer()
            return
        }

        // Replacing a source does not require a new playback thread or GL surface.
        val current = player ?: createPlayer(context).also {
            player = it
            it.addListener(this)
            vrPlayer.player = it
            vrPlayer.onResume()
        }
        current.playWhenReady = autoPlay
        current.repeatMode = if (repeat) Player.REPEAT_MODE_ALL else Player.REPEAT_MODE_OFF
        current.setMediaSource(source)
        current.prepare()
    }

    fun releasePlayer() {
        val current = player ?: return
        player = null
        current.releaseFrom(vrPlayer, this)
        onChange?.invoke()
    }

    fun onStart() {
        if (player == null && videoUrl.isNotBlank()) {
            initializePlayer(videoUrl, isAutoPlay, isRepeat)
        }
    }

    fun onStop() = releasePlayer()

    fun dispose() = releasePlayer()

    fun play() {
        player?.play()
    }

    fun stop() {
        player?.pause()
    }

    fun reset() {
        player?.playWhenReady = isAutoPlay
        player?.seekTo(0L)
    }

    fun seekTo(millisecond: Double) {
        jumpTo(getCurrentPosition() + millisecond)
    }

    fun jumpTo(millisecond: Double) {
        val duration = getDuration()
        val target = millisecond.toLong().coerceAtLeast(0L)
        player?.seekTo(if (duration > 0) target.coerceAtMost(duration) else target)
    }

    fun getPlaying(): Boolean {
        return player?.isPlaying == true
    }

    fun getCurrentPosition(): Long {
        player?.currentPosition?.let {
            return it
        }
        return 0L
    }

    fun getDuration(): Long = player?.duration?.coerceAtLeast(0L) ?: 0L
}
