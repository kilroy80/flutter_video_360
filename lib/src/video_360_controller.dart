import 'dart:async';

import 'package:video_360/src/video_360_play_info.dart';
import 'package:video_360/video_360_platform_interface.dart';

typedef Video360ControllerPlayInfo = void Function(Video360PlayInfo playInfo);

class Video360Controller {
  Video360Controller({
    required this.id,
    this.url,
    this.width,
    this.height,
    this.isRepeat,
    this._onPlayInfo,
  }) {
    init(url ?? '', width ?? 0.0, height ?? 0.0, isRepeat ?? false);
  }

  final int id;
  final String? url;
  final double? width;
  final double? height;
  final bool? isRepeat;
  final _platform = Video360Platform.instance;
  Video360ControllerPlayInfo? _onPlayInfo;
  Video360ControllerPlayInfo? get onPlayInfo => _onPlayInfo;
  StreamSubscription<Video360PlayInfo>? playInfoStream;
  bool _disposed = false;

  void updateCallback(Video360ControllerPlayInfo? callback) {
    if (_disposed) return;
    _onPlayInfo = callback;
    if (callback == null) {
      playInfoStream?.cancel();
      playInfoStream = null;
    } else {
      playInfoStream ??= _platform.watch(id).listen((info) {
        if (!_disposed) _onPlayInfo?.call(info);
      });
    }
  }

  Future<void> init(
    String url,
    double width,
    double height,
    bool isRepeat,
  ) async {
    if (_disposed) return;
    await _platform.init(id, url, width, height, isRepeat);
    updateCallback(_onPlayInfo);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _onPlayInfo = null;
    final subscription = playInfoStream;
    playInfoStream = null;
    try {
      await subscription?.cancel();
    } finally {
      await _platform.dispose(id);
    }
  }

  Future<void> play() async {
    if (_disposed) return;
    await _platform.play(id);
  }

  Future<void> stop() async {
    if (_disposed) return;
    await _platform.stop(id);
  }

  Future<void> reset() async {
    if (_disposed) return;
    await _platform.reset(id);
  }

  Future<void> jumpTo(double millisecond) async {
    if (_disposed) return;
    await _platform.jumpTo(id, millisecond);
  }

  Future<void> seekTo(double millisecond) async {
    if (_disposed) return;
    await _platform.seekTo(id, millisecond);
  }

  Future<void> onPanUpdate(bool isStart, double x, double y) async {
    if (_disposed) return;
    await _platform.onPanUpdate(id, isStart, x, y);
  }

  Future<bool> isPlaying() async {
    if (_disposed) return false;
    return await _platform.isPlaying(id);
  }

  Future<int> getCurrentPosition() async {
    if (_disposed) return 0;
    return await _platform.getCurrentPosition(id);
  }

  Future<int> getDuration() async {
    if (_disposed) return 0;
    return await _platform.getDuration(id);
  }
}
