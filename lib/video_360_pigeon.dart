import 'package:flutter/services.dart';

import 'src/video_360_api.g.dart';
import 'src/video_360_quality.dart';
import 'src/video_360_play_info.dart';
import 'video_360_platform_interface.dart';

class PigeonVideo360 extends Video360Platform {
  Video360Host _host(int id) => Video360Host(messageChannelSuffix: '$id');

  Video360QualityState _quality(QualitySnapshot snapshot) {
    Video360Quality convert(QualityTrack t) => Video360Quality(
      id: t.id,
      width: t.width,
      height: t.height,
      bitrate: t.bitrate,
    );
    return (
      tracks: List.unmodifiable(snapshot.tracks.map(convert)),
      current: snapshot.current == null ? null : convert(snapshot.current!),
    );
  }

  @override
  Stream<Video360QualityState> watchQuality(int viewId) =>
      _host(viewId).qualityEvents().map(_quality);

  @override
  Future<Video360QualityState> qualitySnapshot(int viewId) async =>
      _quality(await _host(viewId).qualitySnapshot());

  @override
  Future<void> setQuality(int viewId, int? trackId) =>
      _host(viewId).setQuality(trackId);

  @override
  Stream<Video360PlayInfo> watch(int viewId) =>
      _host(viewId)
          .playbackEvents()
          .map(
            (value) => Video360PlayInfo(
              duration: value.position,
              total: value.duration,
              isPlaying: value.playing,
            ),
          )
          .distinct();

  @override
  Future<void> init(
    int viewId,
    String url,
    double width,
    double height,
    bool loop,
  ) => _host(viewId).initialize(url, width, height, loop);

  @override
  Future<void> setLoop(int viewId, bool enabled) =>
      _host(viewId).setLoop(enabled);

  @override
  Future<void> setUseSensor(int viewId, bool enabled) =>
      _host(viewId).setUseSensor(enabled);

  @override
  Future<void> dispose(int viewId) async {
    try {
      await _host(viewId).dispose();
    } on PlatformException catch (error) {
      // Flutter may already have destroyed the native platform view.
      if (error.code != 'channel-error') rethrow;
    }
  }

  @override
  Future<void> play(int viewId) => _host(viewId).play();
  @override
  Future<void> stop(int viewId) => _host(viewId).stop();
  @override
  Future<void> reset(int viewId) => _host(viewId).reset();
  @override
  Future<void> jumpTo(int viewId, double millisecond) =>
      _host(viewId).jumpTo(millisecond);
  @override
  Future<void> seekTo(int viewId, double millisecond) =>
      _host(viewId).seekTo(millisecond);
  @override
  Future<void> onPanUpdate(int viewId, bool isStart, double x, double y) =>
      _host(viewId).pan(isStart, x, y);
  @override
  Future<bool> isPlaying(int viewId) async =>
      (await _host(viewId).snapshot()).playing;
  @override
  Future<int> getCurrentPosition(int viewId) async =>
      (await _host(viewId).snapshot()).position;
  @override
  Future<int> getDuration(int viewId) async =>
      (await _host(viewId).snapshot()).duration;
}
