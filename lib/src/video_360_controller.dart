import 'dart:async';

import 'package:video_360/src/video_360_orientation.dart';
import 'package:video_360/src/video_360_play_info.dart';
import 'package:video_360/video_360_platform_interface.dart';

/// Callback invoked when updated playback information is received.
typedef Video360ControllerPlayInfo = void Function(Video360PlayInfo playInfo);

/// Controls a [Video360View] instance and streams playback updates.
class Video360Controller {
  /// Creates a controller bound to the native platform view with [id].
  Video360Controller({
    required this.id,
    this.url,
    this.width,
    this.height,
    this.autoPlay = false,
    this._loop = false,
    this._useSensor = true,
    this._onPlayInfo,
  }) {
    if (!_useSensor) unawaited(_platform.setUseSensor(id, false));
    init(url ?? '', width ?? 0.0, height ?? 0.0, _loop, autoPlay: autoPlay);
  }

  /// Platform view identifier.
  final int id;

  /// Initial video URL passed to the player.
  final String? url;

  /// Initial viewport width.
  final double? width;

  /// Initial viewport height.
  final double? height;

  /// Initial automatic playback preference.
  final bool autoPlay;

  bool _useSensor;

  /// Whether device motion is requested in addition to touch.
  bool get useSensor => _useSensor;

  /// Toggle device motion for this view without reloading the video.
  Future<void> setUseSensor(bool enabled) async {
    if (_disposed) return;
    await _platform.setUseSensor(id, enabled);
    _useSensor = enabled;
  }

  bool _loop;

  /// Whether playback repeats automatically when finished.
  bool get loop => _loop;

  int _playbackRequest = 0;
  final _platform = Video360Platform.instance;
  Video360ControllerPlayInfo? _onPlayInfo;

  /// Current callback for receiving [Video360PlayInfo] updates.
  Video360ControllerPlayInfo? get onPlayInfo => _onPlayInfo;

  /// Active subscription receiving playback updates from the platform.
  StreamSubscription<Video360PlayInfo>? playInfoStream;
  bool _disposed = false;

  /// Replaces the playback info [callback] and manages the native subscription.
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

  /// Initializes or reloads the native player with the given video settings.
  Future<void> init(
    String url,
    double width,
    double height,
    bool loop, {
    bool autoPlay = false,
  }) async {
    if (_disposed) return;
    final request = ++_playbackRequest;
    _loop = loop;
    await _platform.init(id, url, width, height, loop);
    updateCallback(_onPlayInfo);
    // A later load or manual playback command takes precedence.
    if (autoPlay && url.isNotEmpty && request == _playbackRequest) {
      await play();
    }
  }

  /// Changes repeat mode without seeking or reloading the video.
  Future<void> setLoop(bool enabled) async {
    if (_disposed) return;
    await _platform.setLoop(id, enabled);
    _loop = enabled;
  }

  /// Cancels playback subscriptions and releases native resources.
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

  /// Requests a window rotation while keeping the video aligned with the UI.
  Future<void> setOrientation(Video360Orientation orientation) async {
    if (_disposed) return;
    await orientation.apply();
  }

  /// Resumes from a pause or starts from the beginning after playback ends.
  Future<void> play() async {
    if (_disposed) return;
    _playbackRequest++;
    await _platform.play(id);
  }

  /// Pauses or stops video playback.
  Future<void> stop() async {
    if (_disposed) return;
    _playbackRequest++;
    await _platform.stop(id);
  }

  /// Resets the video player state.
  Future<void> reset() async {
    if (_disposed) return;
    _playbackRequest++;
    await _platform.reset(id);
  }

  /// Jumps playback directly to [millisecond].
  Future<void> jumpTo(double millisecond) async {
    if (_disposed) return;
    await _platform.jumpTo(id, millisecond);
  }

  /// Seeks playback relative to or at [millisecond].
  Future<void> seekTo(double millisecond) async {
    if (_disposed) return;
    await _platform.seekTo(id, millisecond);
  }

  /// Sends pan gesture updates to rotate the 360-degree viewport.
  Future<void> onPanUpdate(bool isStart, double x, double y) async {
    if (_disposed) return;
    await _platform.onPanUpdate(id, isStart, x, y);
  }

  /// Returns whether the video is currently playing.
  Future<bool> isPlaying() async {
    if (_disposed) return false;
    return await _platform.isPlaying(id);
  }

  /// Returns the current playback position in milliseconds.
  Future<int> getCurrentPosition() async {
    if (_disposed) return 0;
    return await _platform.getCurrentPosition(id);
  }

  /// Returns the total video duration in milliseconds.
  Future<int> getDuration() async {
    if (_disposed) return 0;
    return await _platform.getDuration(id);
  }
}
