import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:flutter/foundation.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:web/web.dart' as web;

import 'src/video_360_play_info.dart';
import 'src/web/video_360_web_panorama.dart';
import 'video_360_platform_interface.dart';

const _hlsModuleUrl =
    'https://cdn.jsdelivr.net/npm/hls.js@1.7.5/dist/hls.light.min.mjs';

extension type _Hls(JSObject _) implements JSObject {
  external void attachMedia(web.HTMLVideoElement video);
  external void loadSource(String url);
  external void destroy();
}

extension type _HlsModule(JSObject _) implements JSObject {
  external bool isSupported();
  @JS('default')
  external JSFunction get constructor;
}

/// Flutter web implementation using HTML video and a WebGL panorama.
class Video360Web extends Video360Platform {
  /// Registers the canvas factory and browser playback backend.
  static void registerWith(Registrar registrar) {
    Video360Platform.instance = Video360Web();
    ui_web.platformViewRegistry.registerViewFactory('kino_video_360', (int id) {
      return web.HTMLCanvasElement()
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.pointerEvents = 'none';
    });
  }

  final _players = <int, _Player>{};

  @override
  Future<void> init(
    int viewId,
    String url,
    double width,
    double height,
    bool loop,
  ) {
    final player = _players.putIfAbsent(
      viewId,
      () => _Player(
        ui_web.platformViewRegistry.getViewById(viewId)
            as web.HTMLCanvasElement,
      ),
    );
    return player.load(url, loop);
  }

  @override
  Stream<Video360PlayInfo> watch(int viewId) =>
      _players[viewId]!.events.stream.distinct();

  @override
  Future<void> dispose(int viewId) async => _players.remove(viewId)?.dispose();

  @override
  Future<void> play(int viewId) async => _players[viewId]?.play();

  @override
  Future<void> stop(int viewId) async => _players[viewId]?.pause();

  @override
  Future<void> setLoop(int viewId, bool enabled) async {
    _players[viewId]?.video.loop = enabled;
  }

  @override
  Future<void> reset(int viewId) async {
    final player = _players[viewId];
    player?.pause();
    player?.seek(0);
  }

  @override
  Future<void> jumpTo(int viewId, double millisecond) async =>
      _players[viewId]?.seek(millisecond);

  @override
  Future<void> seekTo(int viewId, double millisecond) async {
    final player = _players[viewId];
    if (player != null) player.seek(player.position + millisecond);
  }

  @override
  Future<void> onPanUpdate(
    int viewId,
    bool isStart,
    double x,
    double y,
  ) async => _players[viewId]?.panorama.pan(isStart, x, y);

  @override
  Future<bool> isPlaying(int viewId) async =>
      _players[viewId]?.playing ?? false;

  @override
  Future<int> getCurrentPosition(int viewId) async =>
      _players[viewId]?.position ?? 0;

  @override
  Future<int> getDuration(int viewId) async => _players[viewId]?.total ?? 0;
}

class _Player {
  _Player(web.HTMLCanvasElement canvas) {
    panorama = Panorama(canvas, video);
    events.onListen = _publish;
    for (final stream in [
      video.onTimeUpdate,
      video.onDurationChange,
      video.onPlaying,
      video.onPause,
      video.onEnded,
      video.onSeeked,
      video.onLoadedData,
      video.onCanPlay,
      video.onError,
    ]) {
      _listeners.add(
        stream.listen((event) {
          if (event.type == 'error' ||
              (event.type == 'seeked' && !video.seeking)) {
            _seekTarget = null;
          }
          if (event.type == 'error') {
            debugPrint(
              'video_360: ${video.error?.message ?? "Video unavailable"}',
            );
          }
          // Progress and duration events carry metadata, not new frames.
          if (event.type != 'timeupdate' && event.type != 'durationchange') {
            panorama.redraw();
          }
          _publish();
        }),
      );
    }
  }

  final video = web.HTMLVideoElement()
    ..crossOrigin = 'anonymous'
    ..playsInline = true
    ..preload = 'auto';
  late final Panorama panorama;
  final events = StreamController<Video360PlayInfo>.broadcast();
  final _listeners = <StreamSubscription<web.Event>>[];
  _Hls? _hls;
  int _generation = 0;
  bool _wantsPlay = false;
  bool _ready = false;

  // The browser can still report the previous time while decoding a seek.
  int? _seekTarget;
  int get position => _seekTarget ?? (video.currentTime * 1000).round();
  int get total =>
      video.duration.isFinite ? (video.duration * 1000).round() : 0;
  bool get playing => !video.paused && !video.ended;

  void _publish() {
    if (events.hasListener && !events.isClosed) {
      events.add(
        Video360PlayInfo(duration: position, total: total, isPlaying: playing),
      );
    }
  }

  void _clear() {
    _generation++;
    _seekTarget = null;
    _ready = false;
    pause();
    _hls?.destroy();
    _hls = null;
    video.removeAttribute('src');
    video.load();
  }

  Future<void> load(String url, bool loop) async {
    _clear();
    panorama.redraw();
    video.loop = loop;
    _publish();
    if (url.isEmpty) return;
    final generation = _generation;
    final uri = Uri.parse(web.document.baseURI).resolve(url);
    try {
      if (uri.path.toLowerCase().endsWith('.m3u8') &&
          video.canPlayType('application/vnd.apple.mpegurl').isEmpty) {
        final module = _HlsModule(
          await importModule(_hlsModuleUrl.toJS).toDart,
        );
        if (_generation != generation) return;
        if (!module.isSupported()) {
          throw UnsupportedError('HLS requires Media Source Extensions');
        }
        final hls = _Hls(module.constructor.callAsConstructor<JSObject>());
        _hls = hls;
        hls.attachMedia(video);
        hls.loadSource(uri.toString());
      } else {
        video.src = uri.toString();
      }
      _ready = true;
      if (_wantsPlay) await play();
    } catch (error) {
      debugPrint('video_360: Could not load video: $error');
    }
  }

  Future<void> play() async {
    _wantsPlay = true;
    if (!_ready) return;
    if (video.ended) video.currentTime = 0;
    try {
      await video.play().toDart;
    } catch (error) {
      // Browsers may require a click before playback with audio.
      if (_wantsPlay) {
        debugPrint('video_360: Playback did not start: $error');
        _publish();
      }
    }
  }

  void pause() {
    _wantsPlay = false;
    video.pause();
  }

  void seek(double ms) {
    if (!ms.isFinite || !_ready) return;
    final target = ms.clamp(0, total > 0 ? total : double.infinity);
    video.currentTime = target / 1000;
    _seekTarget = video.seeking ? target.round() : null;
    // Update the slider before its drag preview is replaced on the next frame.
    _publish();
  }

  void dispose() {
    for (final listener in _listeners) {
      listener.cancel();
    }
    _clear();
    panorama.dispose();
    events.close();
  }
}
