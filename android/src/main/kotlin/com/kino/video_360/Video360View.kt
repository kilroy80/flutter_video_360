package com.kino.video_360

import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.ContextWrapper
import android.os.Bundle
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.LifecycleOwner
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import io.flutter.plugin.common.BinaryMessenger
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.platform.PlatformView

class Video360View(context: Context,
                   private val messenger: BinaryMessenger,
                   id: Int)
    : PlatformView, Video360Host {

    private val observer = LifecycleEventObserver { _, event ->
        when (event) {
            Lifecycle.Event.ON_RESUME -> videoView.setActive(true)
            Lifecycle.Event.ON_PAUSE -> videoView.setActive(false)
            Lifecycle.Event.ON_STOP -> videoView.suspendDecoding()
            Lifecycle.Event.ON_DESTROY -> dispose()
            else -> Unit
        }
    }

    private val suffix = id.toString()
    private val handler = Handler(Looper.getMainLooper())
    private val sinks = mutableSetOf<Video360ApiPigeonEventSink<Playback>>()
    private val qualitySinks = mutableSetOf<Video360ApiPigeonEventSink<QualitySnapshot>>()
    private val tick = Runnable { publish() }
    private val application = context.applicationContext as Application
    private val hostActivity = context.findActivity()
    private var activityLifecycleCallbacks: Application.ActivityLifecycleCallbacks? = null
    private var isDisposed = false

    private val videoView = Video360UIView(context)

    init {
        Video360Host.setUp(messenger, this, suffix)

        val layout = ViewGroup.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT
        )
        videoView.layoutParams = layout

        videoView.onChange = ::publish
        videoView.onQualityChange = {
            if (qualitySinks.isNotEmpty()) {
                val state = qualitySnapshot()
                qualitySinks.forEach { it.success(state) }
            }
        }
        setupLifeCycle()
    }

    override fun qualitySnapshot() = videoView.qualitySnapshot()
    override fun setQuality(trackId: Long?) = videoView.setQuality(trackId)
    override fun qualityEvents(sink: Video360ApiPigeonEventSink<QualitySnapshot>): AutoCloseable {
        qualitySinks.add(sink)
        sink.success(qualitySnapshot())
        return AutoCloseable { qualitySinks.remove(sink) }
    }

    override fun playbackEvents(sink: Video360ApiPigeonEventSink<Playback>): AutoCloseable {
        sinks.add(sink)
        if (sinks.size == 1) publish() else sink.success(snapshot())
        return AutoCloseable {
            sinks.remove(sink)
            if (sinks.isEmpty()) handler.removeCallbacks(tick)
        }
    }

    private fun publish() {
        handler.removeCallbacks(tick)
        if (sinks.isEmpty()) return
        val state = snapshot()
        sinks.forEach { it.success(state) }
        if (state.playing) handler.postDelayed(tick, 250)
    }

    override fun initialize(url: String, width: Double, height: Double, repeatVideo: Boolean) {
        videoView.initializePlayer(url, false, repeatVideo)
        publish()
    }

    override fun snapshot() = Playback(
        videoView.getCurrentPosition(), videoView.getDuration(), videoView.getPlaying()
    )

    override fun setUseSensor(enabled: Boolean) = videoView.setUseSensor(enabled)
    override fun setLoop(enabled: Boolean) = videoView.setLoop(enabled)
    override fun play() = videoView.play()
    override fun stop() = videoView.stop()
    override fun reset() = videoView.reset()
    override fun jumpTo(milliseconds: Double) = videoView.jumpTo(milliseconds)
    override fun seekTo(milliseconds: Double) = videoView.seekTo(milliseconds)
    override fun pan(start: Boolean, x: Double, y: Double) = Unit

    private fun setupLifeCycle() {
        val lifecycle = (hostActivity as? LifecycleOwner)?.lifecycle
        if (lifecycle != null) {
            videoView.setActive(lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED))
            lifecycle.addObserver(observer)
            return
        }
        val callbacks = object : Application.ActivityLifecycleCallbacks {
            override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) = Unit
            override fun onActivityStarted(activity: Activity) = Unit
            override fun onActivityStopped(activity: Activity) {
                if (activity === hostActivity) videoView.suspendDecoding()
            }
            override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit

            override fun onActivityResumed(activity: Activity) {
                if (activity === hostActivity) videoView.setActive(true)
            }

            override fun onActivityPaused(activity: Activity) {
                if (activity === hostActivity) videoView.setActive(false)
            }

            override fun onActivityDestroyed(activity: Activity) {
                if (activity !== hostActivity) return
                this@Video360View.dispose()
            }
        }

        activityLifecycleCallbacks = callbacks
        application.registerActivityLifecycleCallbacks(callbacks)
    }

    override fun getView(): View {
        return videoView
    }

    override fun dispose() {
        if (isDisposed) return
        isDisposed = true

        (hostActivity as? LifecycleOwner)?.lifecycle?.removeObserver(observer)
        activityLifecycleCallbacks?.let(application::unregisterActivityLifecycleCallbacks)
        activityLifecycleCallbacks = null
        videoView.onQualityChange = null
        qualitySinks.toList().forEach { it.endOfStream() }
        qualitySinks.clear()
        videoView.onChange = null
        handler.removeCallbacks(tick)
        sinks.toList().forEach { it.endOfStream() }
        sinks.clear()
        Video360Host.setUp(messenger, null, suffix)
        videoView.dispose()
    }

    private tailrec fun Context.findActivity(): Activity? = when (this) {
        is Activity -> this
        is ContextWrapper -> baseContext.findActivity()
        else -> null
    }
}
