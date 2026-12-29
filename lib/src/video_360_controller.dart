import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_360/src/video_360_orientation.dart';
import 'package:video_360/src/video_360_play_info.dart';
import 'package:video_360/src/video_360_quality.dart';
import 'package:video_360/src/video_360_source.dart';
import 'package:video_360/video_360_platform_interface.dart';

/// Callback invoked when updated playback information is received.
typedef Video360ControllerPlayInfo = void Function(Video360PlayInfo playInfo);

/// Controls one video view and streams playback updates.
/// Get this controller from the view’s `onVideo360ViewCreated` callback.
class Video360Controller {
  /// Creates a controller bound to the platform view with [id].
  Video360Controller({
    required this.id,
    Video360Source? source,
    bool autoPlay = false,
    bool loop = false,
    bool useSensor = true,
    this._onPlayInfo,
    this._onQualityListChanged,
    this._onCurrentQualityChanged,
    this.width,
    this.height,
    @Deprecated('Use source instead.') String? url,
  }) {
    if (source != null && url != null) {
      throw ArgumentError('Provide only one video source.');
    }
    final initialSource = source ?? (url == null ? null : Video360WebUri(url));
    initialSource?.checkSupported();
    unawaited(
      load(
        source: initialSource,
        autoPlay: autoPlay,
        loop: loop,
        useSensor: useSensor,
      ),
    );
  }

  /// Platform view identifier.
  final int id;

  Video360Source? _source;
  bool _autoPlay = false;

  /// Source supplied to the latest [load], or null when cleared.
  Video360Source? get source => _source;

  @Deprecated('Use source instead.')
  String? get url => source?.value;

  /// Initial viewport width.
  final double? width;

  /// Initial viewport height.
  final double? height;

  /// Automatic playback preference for the latest load.
  bool get autoPlay => _autoPlay;

  bool _useSensor = true;

  /// Whether device motion is requested in addition to touch.
  bool get useSensor => _useSensor;

  /// Toggle device motion for this view without reloading the video.
  Future<void> setUseSensor(bool enabled) async {
    if (_disposed) return;
    _useSensor = enabled;
    await _platform.setUseSensor(id, enabled);
  }

  bool _loop = false;

  /// Whether playback repeats automatically when finished.
  bool get loop => _loop;

  ValueChanged<List<Video360Quality>>? _onQualityListChanged;
  ValueChanged<Video360Quality?>? _onCurrentQualityChanged;
  StreamSubscription<Video360QualityState>? _qualitySubscription;
  Video360QualityState? _lastQuality;
  int _generation = 0;
  bool _loading = false;
  Video360Quality? _selectedQuality;

  /// The requested quality, or null for automatic selection.
  Video360Quality? get selectedQuality => _selectedQuality;

  /// Manual selection sets a preferred maximum on iOS and locks a track elsewhere.
  Video360QualityMode get qualityMode => _selectedQuality == null
      ? Video360QualityMode.auto
      : !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
      ? Video360QualityMode.maximum
      : Video360QualityMode.fixed;

  /// Returns available HLS renditions, or an empty list until loaded.
  Future<List<Video360Quality>> getQualityList() async =>
      (await _quality()).tracks;

  /// The active rendition, which may differ from the requested quality.
  Future<Video360Quality?> getCurrentQuality() async =>
      (await _quality()).current;

  Future<Video360QualityState> _quality() async {
    if (_disposed || _loading || _source == null) return emptyQualityState;
    final generation = _generation;
    final state = await _platform.qualitySnapshot(id);
    return generation == _generation && !_disposed ? state : emptyQualityState;
  }

  /// Selects a rendition (a preferred maximum on iOS). Pass null for Auto.
  Future<void> setQuality(Video360Quality? quality) async {
    if (_disposed || _loading || _source == null) return;
    final generation = _generation;
    if (quality != null && !(await getQualityList()).contains(quality)) {
      if (generation != _generation || _disposed) return;
      throw ArgumentError.value(
        quality,
        'quality',
        'Unavailable for this source',
      );
    }
    if (_disposed || generation != _generation) return;
    await _platform.setQuality(id, quality?.id);
    if (!_disposed && generation == _generation) _selectedQuality = quality;
  }

  void updateQualityCallbacks(
    ValueChanged<List<Video360Quality>>? list,
    ValueChanged<Video360Quality?>? current,
  ) {
    if (_disposed) return;
    final added =
        (_onQualityListChanged == null && list != null) ||
        (_onCurrentQualityChanged == null && current != null);
    _onQualityListChanged = list;
    _onCurrentQualityChanged = current;
    if (list == null && current == null || added) {
      _qualitySubscription?.cancel();
      _qualitySubscription = null;
      _lastQuality = null;
    }
    if (_loading || (list == null && current == null)) return;
    final generation = _generation;
    _qualitySubscription ??= _platform.watchQuality(id).listen((state) {
      if (_disposed || generation != _generation) return;
      final old = _lastQuality;
      _lastQuality = state;
      if (!listEquals(old?.tracks, state.tracks)) {
        _onQualityListChanged?.call(state.tracks);
      }
      if (!_disposed &&
          generation == _generation &&
          (old == null || old.current != state.current)) {
        _onCurrentQualityChanged?.call(state.current);
      }
    });
  }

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

  /// Loads a network video, bundled asset or local file.
  /// Pass `source: null` to clear the video. Playback starts manually by default.
  /// Unspecified loop and sensor options retain their current values.
  Future<void> load({
    required Video360Source? source,
    bool autoPlay = false,
    bool? loop,
    bool? useSensor,
    double? width,
    double? height,
  }) async {
    if (_disposed) return;
    source?.checkSupported();
    final generation = ++_generation;
    _loading = true;
    _qualitySubscription?.cancel();
    _qualitySubscription = null;
    _lastQuality = null;
    _selectedQuality = null;
    _source = source;
    _autoPlay = autoPlay;
    _loop = loop ?? _loop;
    final request = ++_playbackRequest;
    await Future.wait([
      if (useSensor != null && useSensor != _useSensor) setUseSensor(useSensor),
      _platform.init(
        id,
        source?.location ?? '',
        width ?? this.width ?? 0,
        height ?? this.height ?? 0,
        _loop,
      ),
    ]);
    if (_disposed || generation != _generation) return;
    _loading = false;
    updateQualityCallbacks(_onQualityListChanged, _onCurrentQualityChanged);
    updateCallback(_onPlayInfo);
    if (autoPlay &&
        source != null &&
        source.value.isNotEmpty &&
        request == _playbackRequest) {
      await play();
    }
  }

  /// Compatibility wrapper for callers using positional arguments.
  Future<void> init(
    String url,
    double width,
    double height,
    bool loop, {
    bool autoPlay = false,
  }) => load(
    source: Video360WebUri(url),
    width: width,
    height: height,
    loop: loop,
    autoPlay: autoPlay,
  );

  /// Shorthand for loading a local file with the current view settings.
  Future<void> loadFile(String path, {bool autoPlay = false}) =>
      load(source: Video360FileUri(path), autoPlay: autoPlay);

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
      await _qualitySubscription?.cancel();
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

  /// Pauses playback at the current position. Call [play] to resume.
  Future<void> stop() async {
    if (_disposed) return;
    _playbackRequest++;
    await _platform.stop(id);
  }

  /// Returns to the beginning. Android and web pause, while iOS starts playback.
  Future<void> reset() async {
    if (_disposed) return;
    _playbackRequest++;
    await _platform.reset(id);
  }

  /// Jumps to [millisecond] milliseconds from the start of the video.
  Future<void> jumpTo(double millisecond) async {
    if (_disposed) return;
    await _platform.jumpTo(id, millisecond);
  }

  /// Moves by [millisecond] milliseconds relative to the current position.
  /// Use a negative value to go back or [jumpTo] for an absolute position.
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
