import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_360/video_360.dart';

const _mint = Color(0xFF72F5CB);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: MyApp()));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Video360Controller? controller;
  bool loop = false;
  bool showFlight = false;
  static const panoramaUrl = String.fromEnvironment(
    'VIDEO_360_URL',
    defaultValue:
        'https://naver.github.io/egjs-view360/pano/equirect/m3u8/equi.m3u8',
  );
  static const flightUrl =
      'https://videos.electroteque.org/360/hls/ultra_light_flight.m3u8';
  List<Video360Quality> qualities = const [];
  Video360Quality? currentQuality;

  Future<void> _chooseQuality(int id) async {
    final player = controller;
    if (player == null) return;
    final quality = qualities.where((q) => q.id == id).firstOrNull;
    if (id != -1 && quality == null) return;
    await player.setQuality(quality);
    if (mounted) setState(() {});
  }

  Widget _qualityMenu() {
    final maximum = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final selected = controller?.selectedQuality;
    final current = currentQuality;
    final sorted = qualities.toList()
      ..sort((a, b) => b.height.compareTo(a.height));
    final label = selected == null
        ? 'Auto'
        : maximum
        ? 'Max'
        : 'Fixed';
    return PopupMenuButton<int>(
      tooltip: 'Video quality',
      onSelected: _chooseQuality,
      itemBuilder: (_) => [
        CheckedPopupMenuItem(
          value: -1,
          checked: selected == null,
          child: const Text('Auto'),
        ),
        for (final q in sorted)
          CheckedPopupMenuItem(
            value: q.id,
            checked: selected == q,
            child: Text(
              [
                if (maximum) 'Max',
                if (q.height > 0) '${q.width} × ${q.height}',
                if (q.bitrate > 0)
                  '${(q.bitrate / 1000000).toStringAsFixed(2)} Mbps',
                if (q.height == 0 && q.bitrate == 0) 'Track ${q.id + 1}',
              ].join(' '),
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        child: Text(
          current != null && current.height > 0
              ? '$label · ${current.height}p'
              : label,
          style: const TextStyle(color: _mint, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  final fullscreenChanges = Video360Orientation.webFullscreenChanges;
  final progress = ValueNotifier<Video360PlayInfo?>(null);

  @override
  void dispose() {
    Video360Orientation.system.apply();
    progress.dispose();
    super.dispose();
  }

  void _rotate(bool landscape) {
    controller?.setOrientation(
      landscape ? Video360Orientation.landscape : Video360Orientation.portrait,
    );
  }

  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return PopScope(
      canPop: kIsWeb || !landscape,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && landscape) _rotate(false);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              Video360View(
                source: Video360WebUri(showFlight ? flightUrl : panoramaUrl),
                onQualityListChanged: (list) =>
                    setState(() => qualities = list),
                onCurrentQualityChanged: (quality) =>
                    setState(() => currentQuality = quality),
                autoPlay: true,
                loop: loop,
                onVideo360ViewCreated: (value) {
                  setState(() => controller = value);
                },
                onPlayInfo: (info) => progress.value = info,
              ),
              // Keep the center of the panorama free for native drag gestures.
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: const [
                        Color(0xBD050B14),
                        Colors.transparent,
                        Colors.transparent,
                        Color(0xFA050B14),
                      ],
                      stops: landscape
                          ? const [0, .30, .62, 1]
                          : const [0, .18, .66, 1],
                    ),
                  ),
                ),
              ),
              SafeArea(
                minimum: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: IconTheme(
                  data: const IconThemeData(color: Colors.white, size: 26),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.threesixty_rounded,
                            color: _mint,
                            size: 34,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              '360° VIDEO',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.6,
                              ),
                            ),
                          ),
                          if (qualities.length > 1) _qualityMenu(),
                          IconButton(
                            tooltip: loop ? 'Disable loop' : 'Enable loop',
                            icon: const Icon(Icons.repeat_rounded),
                            color: loop ? _mint : Colors.white,
                            onPressed: () => setState(() => loop = !loop),
                          ),
                          PopupMenuButton<int>(
                            // Avoid stale semantics during source changes.
                            popUpAnimationStyle: AnimationStyle.noAnimation,
                            tooltip: 'Playback options',
                            icon: const Icon(
                              Icons.more_horiz_rounded,
                              color: Colors.white,
                            ),
                            onSelected: (value) {
                              if (value == -1) {
                                setState(() {
                                  showFlight = !showFlight;
                                  qualities = const [];
                                  currentQuality = null;
                                  progress.value = null;
                                });
                              } else if (value == 0) {
                                controller?.reset();
                              } else {
                                controller?.jumpTo(value.toDouble());
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: -1,
                                child: Text(
                                  showFlight
                                      ? 'Back to first video'
                                      : '360° flight (quality demo)',
                                ),
                              ),
                              const PopupMenuItem(
                                value: 0,
                                child: Text('Restart'),
                              ),
                              const PopupMenuItem(
                                value: 80000,
                                child: Text('Jump to 1:20'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Spacer(),
                      ValueListenableBuilder<Video360PlayInfo?>(
                        valueListenable: progress,
                        builder: (_, info, _) => StreamBuilder<bool>(
                          stream: fullscreenChanges,
                          initialData: Video360Orientation.isWebFullscreen,
                          builder: (_, snapshot) {
                            final expanded = kIsWeb
                                ? snapshot.data == true
                                : landscape;
                            return _Controls(
                              info: info,
                              controller: controller,
                              landscape: landscape,
                              expanded: expanded,
                              onRotate: () => _rotate(!expanded),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Controls extends StatefulWidget {
  const _Controls({
    required this.info,
    required this.controller,
    required this.landscape,
    required this.expanded,
    required this.onRotate,
  });

  final Video360PlayInfo? info;
  final Video360Controller? controller;
  final bool landscape;
  final bool expanded;
  final VoidCallback onRotate;

  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState extends State<_Controls> {
  double? preview;

  String _time(int milliseconds) {
    final duration = Duration(milliseconds: milliseconds);
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${duration.inMinutes}:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final playing = widget.info?.isPlaying ?? false;
    final total = widget.info?.total ?? 0;
    final position = preview?.round() ?? widget.info?.duration ?? 0;
    final time = Text(
      '${_time(position)} / ${_time(total)}',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    );
    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
      ),
      child: Slider(
        activeColor: _mint,
        inactiveColor: Colors.white38,
        max: total > 0 ? total.toDouble() : 1,
        value: position.clamp(0, total).toDouble(),
        onChanged: total > 0
            ? (value) => setState(() => preview = value)
            : null,
        onChangeEnd: (value) {
          controller?.jumpTo(value);
          setState(() => preview = null);
        },
      ),
    );
    final play = IconButton(
      tooltip: playing ? 'Pause' : 'Play',
      style: IconButton.styleFrom(
        backgroundColor: _mint,
        foregroundColor: const Color(0xFF06271F),
        fixedSize: Size.square(widget.landscape ? 48 : 60),
      ),
      icon: Icon(
        playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
        size: 32,
      ),
      onPressed: () => playing ? controller?.stop() : controller?.play(),
    );
    final back = IconButton(
      tooltip: 'Back 2 seconds',
      icon: const Icon(Icons.fast_rewind_rounded),
      color: Colors.white,
      onPressed: () => controller?.seekTo(-2000),
    );
    final forward = IconButton(
      tooltip: 'Forward 2 seconds',
      icon: const Icon(Icons.fast_forward_rounded),
      color: Colors.white,
      onPressed: () => controller?.seekTo(2000),
    );
    final rotate = IconButton(
      tooltip: widget.expanded ? 'Exit full screen' : 'Full screen',
      icon: Icon(
        widget.expanded
            ? Icons.fullscreen_exit_rounded
            : Icons.fullscreen_rounded,
      ),
      color: Colors.white,
      iconSize: 30,
      onPressed: widget.onRotate,
    );
    return LayoutBuilder(
      builder: (_, constraints) {
        if (widget.landscape && constraints.maxWidth >= 460) {
          return Row(
            children: [
              play,
              back,
              forward,
              const SizedBox(width: 6),
              time,
              Expanded(child: slider),
              rotate,
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const SizedBox(width: 12),
                time,
                const Spacer(),
                rotate,
              ],
            ),
            slider,
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                back,
                const SizedBox(width: 24),
                play,
                const SizedBox(width: 24),
                forward,
              ],
            ),
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }
}
