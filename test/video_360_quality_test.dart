import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:video_360/video_360.dart';
import 'package:video_360/video_360_platform_interface.dart';

const low = Video360Quality(id: 0, width: 640, height: 320, bitrate: 500000);
const high = Video360Quality(id: 1, width: 1280, height: 640, bitrate: 1500000);
const url = Video360WebUri('https://example.org/master.m3u8');

class _QualityPlayer extends Video360Platform {
  final events = StreamController<Video360QualityState>.broadcast(sync: true);
  final selected = <int?>[];
  Video360QualityState state = emptyQualityState;
  @override
  Future<void> init(
    int viewId,
    String url,
    double width,
    double height,
    bool loop,
  ) async {
    state = url.endsWith('.m3u8')
        ? (tracks: const [low, high], current: low)
        : emptyQualityState;
  }

  @override
  Future<void> setQuality(int viewId, int? trackId) async =>
      selected.add(trackId);
  @override
  Future<Video360QualityState> qualitySnapshot(int viewId) async => state;
  @override
  Stream<Video360QualityState> watchQuality(int viewId) => events.stream;
  @override
  Future<void> dispose(int viewId) async {}
}

void main() {
  final original = Video360Platform.instance;
  late _QualityPlayer fake;
  setUp(() => Video360Platform.instance = fake = _QualityPlayer());
  tearDown(() async {
    Video360Platform.instance = original;
    await fake.events.close();
  });

  test('Auto is the default and queries work without listeners', () async {
    final player = Video360Controller(id: 1);
    await player.load(source: url);
    expect(fake.events.hasListener, isFalse);
    expect(player.qualityMode, Video360QualityMode.auto);
    expect(await player.getQualityList(), [low, high]);
    await player.setQuality(high);
    expect(player.selectedQuality, high);
    expect(await player.getCurrentQuality(), low);
    await player.setQuality(null);
    expect(fake.selected, [1, null]);
    expect(player.selectedQuality, isNull);
    await player.setQuality(high);
    await player.load(source: const Video360WebUri('sample.mp4'));
    expect(player.qualityMode, Video360QualityMode.auto);
    expect(await player.getQualityList(), isEmpty);
    expect(await player.getCurrentQuality(), isNull);
    await expectLater(player.setQuality(high), throwsArgumentError);
    await player.dispose();
  });

  test(
    'quality callbacks are independent and release their subscription',
    () async {
      final lists = <List<Video360Quality>>[];
      final current = <Video360Quality?>[];
      final player = Video360Controller(
        id: 2,
        onQualityListChanged: lists.add,
        onCurrentQualityChanged: current.add,
      );
      await player.load(source: url);
      fake.events.add(fake.state);
      fake.events.add(fake.state);
      fake.events.add((tracks: [low, high], current: high));
      expect(lists, [
        [low, high],
      ]);
      expect(current, [low, high]);
      player.updateQualityCallbacks(null, null);
      expect(fake.events.hasListener, isFalse);
      player.updateQualityCallbacks(null, current.add);
      await player.load(source: null);
      fake.events.add(emptyQualityState);
      expect(current, [low, high, null]);
      await player.dispose();
      expect(fake.events.hasListener, isFalse);
    },
  );
}
