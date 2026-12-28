package com.kino.video_360

import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.ContextWrapper
import android.os.Bundle
import android.util.Log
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
    : PlatformView, VideoHost {

    private val tag: String = Video360View::class.java.simpleName

    private val suffix = id.toString()
    private val handler = Handler(Looper.getMainLooper())
    private val sinks = mutableSetOf<VideoPigeonEventSink<Playback>>()
    private val tick = Runnable { publish() }
    private val application = context.applicationContext as Application
    private val hostActivity = context.findActivity()
    private var activityLifecycleCallbacks: Application.ActivityLifecycleCallbacks? = null
    private var isDisposed = false

    private val videoView = Video360UIView(context)

    init {
        VideoHost.setUp(messenger, this, suffix)

        val layout = ViewGroup.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT
        )
        videoView.layoutParams = layout

        videoView.onChange = ::publish
        setupLifeCycle()
    }

    override fun playbackEvents(sink: VideoPigeonEventSink<Playback>): AutoCloseable {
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

    override fun setLoop(enabled: Boolean) = videoView.setLoop(enabled)
    override fun play() = videoView.play()
    override fun stop() = videoView.stop()
    override fun reset() = videoView.reset()
    override fun jumpTo(milliseconds: Double) = videoView.jumpTo(milliseconds)
    override fun seekTo(milliseconds: Double) = videoView.seekTo(milliseconds)
    override fun pan(start: Boolean, x: Double, y: Double) = Unit

    private fun setupLifeCycle() {
        val callbacks = object : Application.ActivityLifecycleCallbacks {
            override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {
                Log.d(tag, "onActivityCreated")
            }

            override fun onActivityStarted(activity: Activity) {
                if (activity !== hostActivity) return
                Log.d(tag, "onActivityStarted")
                onStart()
            }

            override fun onActivityResumed(activity: Activity) = Unit

            override fun onActivityPaused(activity: Activity) = Unit

            override fun onActivityStopped(activity: Activity) {
                if (activity !== hostActivity) return
                Log.d(tag, "onActivityStopped")
                onStop()
            }

            override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {
            }

            override fun onActivityDestroyed(activity: Activity) {
                if (activity !== hostActivity) return
                Log.d(tag, "onActivityDestroyed")
                this@Video360View.dispose()
            }
        }

        activityLifecycleCallbacks = callbacks
        application.registerActivityLifecycleCallbacks(callbacks)
    }

    private fun onStart() {
        videoView.onStart()
    }

    private fun onStop() {
        videoView.onStop()
    }

    override fun getView(): View {
        return videoView
    }

    override fun dispose() {
        if (isDisposed) return
        isDisposed = true

        activityLifecycleCallbacks?.let(application::unregisterActivityLifecycleCallbacks)
        activityLifecycleCallbacks = null
        videoView.onChange = null
        handler.removeCallbacks(tick)
        sinks.toList().forEach { it.endOfStream() }
        sinks.clear()
        VideoHost.setUp(messenger, null, suffix)
        videoView.dispose()
    }

    private tailrec fun Context.findActivity(): Activity? = when (this) {
        is Activity -> this
        is ContextWrapper -> baseContext.findActivity()
        else -> null
    }
}
