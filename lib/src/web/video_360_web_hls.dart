import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../../video_360_platform_interface.dart';
import '../video_360_quality.dart';
import 'video_360_web_config.dart';

extension type _Level(JSObject _) implements JSObject {
  external int get width;
  external int get height;
  external int get bitrate;
}

extension type _Hls(JSObject _) implements JSObject {
  external JSArray<_Level> get levels;
  external int get currentLevel;
  external set currentLevel(int value);
  external set loadLevel(int value);
  external void on(String event, JSFunction listener);
  external void attachMedia(web.HTMLVideoElement video);
  external void loadSource(String url);
  external void destroy();
}

@JS('Hls')
external _GlobalHls? get _globalHls;

extension type _GlobalHls(JSFunction _) implements JSFunction {
  external bool isSupported();
}

extension type _Module(JSObject _) implements JSObject {
  external bool isSupported();
  @JS('default')
  external JSFunction get constructor;
}

/// One hls.js instance per source. Destroying it also removes its event handlers.
final class Video360WebHls {
  Video360WebHls._(this._hls);
  final _Hls _hls;

  /// Null selects browser-managed playback without manual quality controls.
  static Future<Video360WebHls?> create(
    String Function(String) canPlayType,
  ) async {
    bool supportsNative() =>
        canPlayType('application/vnd.apple.mpegurl').isNotEmpty ||
        canPlayType('application/x-mpegURL').isNotEmpty;

    try {
      final global = _globalHls;
      if (global != null && global.isSupported()) {
        return Video360WebHls._(_Hls(global.callAsConstructor<JSObject>()));
      }
    } catch (_) {
      // A broken or incompatible global should not prevent module loading.
    }

    try {
      final url = Video360WebConfig.hlsScriptUrl;
      final moduleUrl = Uri.parse(url).hasScheme
          ? url
          : Uri.parse(web.document.baseURI).resolve(url).toString();
      final module = _Module(await importModule(moduleUrl.toJS).toDart);
      if (module.isSupported()) {
        return Video360WebHls._(
          _Hls(module.constructor.callAsConstructor<JSObject>()),
        );
      }
    } catch (_) {
      // The CDN can be unavailable even when the browser supports HLS.
      if (supportsNative()) return null;
      rethrow;
    }
    if (supportsNative()) return null;
    throw UnsupportedError('Neither hls.js nor native HLS is available');
  }

  void load(web.HTMLVideoElement video, String url, void Function() changed) {
    final listener = changed.toJS;
    for (final event in [
      'hlsManifestParsed',
      'hlsLevelsUpdated',
      'hlsLevelSwitched',
    ]) {
      _hls.on(event, listener);
    }
    _hls.attachMedia(video);
    _hls.loadSource(url);
  }

  Video360QualityState get snapshot {
    final levels = _hls.levels.toDart;
    final tracks = List<Video360Quality>.unmodifiable([
      for (final (id, level) in levels.indexed)
        Video360Quality(
          id: id,
          width: level.width,
          height: level.height,
          bitrate: level.bitrate,
        ),
    ]);
    final current = _hls.currentLevel;
    return (
      tracks: tracks,
      current: current < 0 || current >= tracks.length ? null : tracks[current],
    );
  }

  void select(int? id) {
    if (id == null) {
      _hls.loadLevel = -1;
    } else {
      RangeError.checkValidIndex(id, _hls.levels.toDart);
      _hls.currentLevel = id;
    }
  }

  void dispose() => _hls.destroy();
}
