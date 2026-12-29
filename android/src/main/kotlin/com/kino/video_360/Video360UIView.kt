package com.kino.video_360

import android.content.Context
import android.net.Uri
import android.util.AttributeSet
import android.widget.FrameLayout
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.TrackSelectionOverride
import androidx.media3.common.Tracks
import androidx.media3.common.util.Util
import androidx.media3.datasource.DataSource
import androidx.media3.datasource.DefaultDataSource
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.exoplayer.DecoderReuseEvaluation
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.analytics.AnalyticsListener
import androidx.media3.exoplayer.dash.DashMediaSource
import androidx.media3.exoplayer.dash.DefaultDashChunkSource
import androidx.media3.exoplayer.hls.HlsMediaSource
import androidx.media3.exoplayer.smoothstreaming.DefaultSsChunkSource
import androidx.media3.exoplayer.smoothstreaming.SsMediaSource
import androidx.media3.exoplayer.source.MediaSource
import androidx.media3.exoplayer.source.ProgressiveMediaSource
import androidx.media3.exoplayer.upstream.DefaultBandwidthMeter
import androidx.media3.exoplayer.video.spherical.LevelSphereView
import com.kino.video_360.player.createPlayer
import io.flutter.FlutterInjector

class Video360UIView : FrameLayout, Player.Listener {

    var onQualityChange: (() -> Unit)? = null
    private var isHls = false
    private data class Rendition(val group: Tracks.Group, val index: Int, val track: QualityTrack)

    private fun renditions(): List<Rendition> {
        if (!isHls) return emptyList()
        val groups = player?.currentTracks?.groups ?: return emptyList()
        return buildList {
            for (group in groups) {
                if (group.type != C.TRACK_TYPE_VIDEO) continue
                for (index in 0 until group.length) {
                    if (!group.isTrackSupported(index)) continue
                    val format = group.getTrackFormat(index)
                    val track = QualityTrack(size.toLong(), format.width.coerceAtLeast(0).toLong(),
                        format.height.coerceAtLeast(0).toLong(), format.bitrate.coerceAtLeast(0).toLong())
                    add(Rendition(group, index, track))
                }
            }
        }
    }

    fun qualitySnapshot(): QualitySnapshot {
        val available = renditions()
        val format = player?.videoFormat
        val current = format?.let { active ->
            val matching = available.filter {
                it.track.width == active.width.toLong() && it.track.height == active.height.toLong()
            }
            matching.firstOrNull { it.track.bitrate == active.bitrate.toLong() }?.track
                ?: matching.singleOrNull()?.track
                ?: if (isHls && active.width > 0 && active.height > 0)
                    QualityTrack(-1L, active.width.toLong(), active.height.toLong(), active.bitrate.coerceAtLeast(0).toLong())
                else null
        }
        return QualitySnapshot(available.map { it.track }, current)
    }

    fun setQuality(trackId: Long?) {
        val current = player ?: return
        val builder = current.trackSelectionParameters.buildUpon().clearOverridesOfType(C.TRACK_TYPE_VIDEO)
        if (trackId != null) {
            val entry = renditions().first { it.track.id == trackId }
            builder.setOverrideForType(TrackSelectionOverride(entry.group.mediaTrackGroup, entry.index))
        }
        current.trackSelectionParameters = builder.build()
    }

    override fun onTracksChanged(tracks: Tracks) { onQualityChange?.invoke() }
    // Adaptive switches can change bitrate without changing the video dimensions.
    private val formatListener = object : AnalyticsListener {
        override fun onVideoInputFormatChanged(
            eventTime: AnalyticsListener.EventTime,
            format: Format,
            decoderReuseEvaluation: DecoderReuseEvaluation?
        ) {
            onQualityChange?.invoke()
        }
    }

    var onChange: (() -> Unit)? = null

    override fun onPlaybackStateChanged(playbackState: Int) {
        if (playbackState == Player.STATE_ENDED) playback.onEnded()
    }

    override fun onEvents(player: Player, events: Player.Events) {
        onChange?.invoke()
    }

    private lateinit var vrPlayer: LevelSphereView
    private var player: ExoPlayer? = null
    private val playback = PlaybackIntent()
    private var isAutoPlay = false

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
        vrPlayer = LevelSphereView(context)
        addView(vrPlayer, LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT)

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
        val uri = if (url.startsWith("flutter-asset:")) {
            val asset = url.removePrefix("flutter-asset:")
            val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)
            Uri.Builder().scheme("asset").path("/$key").build()
        } else {
            Uri.parse(url)
        }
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

    fun initializePlayer(url: String, autoPlay: Boolean, repeat: Boolean) {
        playback.ended = false
        isAutoPlay = autoPlay
        playback.requested = autoPlay
        val source = if (url.isBlank()) null else
            buildMediaSource(url, buildDataSourceFactory(context, ""))
        isHls = source is HlsMediaSource
        if (source == null) {
            releasePlayer()
            return
        }

        // Replacing a source does not require a new playback thread or GL surface.
        val current = player ?: createPlayer(context).also {
            player = it
            it.addListener(this)
            it.addAnalyticsListener(formatListener)
            vrPlayer.bind(it)
        }
        current.playWhenReady = playback.shouldPlay
        setLoop(repeat)
        setQuality(null)
        current.setMediaSource(source)
        if (playback.active) current.prepare()
    }

    fun setUseSensor(enabled: Boolean) = vrPlayer.setUseSensor(enabled)

    fun setLoop(enabled: Boolean) {
        player?.repeatMode = if (enabled) Player.REPEAT_MODE_ONE else Player.REPEAT_MODE_OFF
    }

    fun releasePlayer() {
        val current = player ?: return
        player = null
        current.removeListener(this)
        current.removeAnalyticsListener(formatListener)
        try {
            current.stop()
            vrPlayer.unbind()
        } finally {
            current.release()
        }
        onChange?.invoke()
    }

    fun setActive(active: Boolean) {
        if (playback.active == active) return
        playback.active = active
        if (!active) player?.pause()
        vrPlayer.setActive(active)
        if (active && player?.playbackState == Player.STATE_IDLE) player?.prepare()
        if (playback.shouldPlay) player?.play()
    }

    // Stop frees the decoder and buffered media while retaining the item and position.
    fun suspendDecoding() {
        setActive(false)
        player?.stop()
    }

    fun dispose() = releasePlayer()

    fun play() {
        val current = player ?: return
        if (playback.ended || current.playbackState == Player.STATE_ENDED) {
            playback.ended = false
            current.seekTo(0L)
        }
        playback.requested = true
        if (playback.shouldPlay) current.play()
    }

    fun stop() {
        playback.requested = false
        player?.pause()
    }

    fun reset() {
        playback.ended = false
        playback.requested = isAutoPlay
        player?.playWhenReady = playback.shouldPlay
        player?.seekTo(0L)
    }

    fun seekTo(millisecond: Double) {
        jumpTo(getCurrentPosition() + millisecond)
    }

    fun jumpTo(millisecond: Double) {
        playback.ended = false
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
