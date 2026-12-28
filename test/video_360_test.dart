import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_360/video_360.dart';
import 'package:video_360/video_360_platform_interface.dart';

class FakePlatform extends Video360Platform {
  final events = StreamController<Video360PlayInfo>.broadcast(sync: true);
  final ready = Completer<void>();
  final calls = <String>[];

  int disposals = 0;
  int subscriptions = 0;

  @override
  Future<void> init(
    int viewId,
    String url,
    double width,
    double height,
    bool isRepeat,
  ) => ready.future;
  @override
  Stream<Video360PlayInfo> watch(int viewId) {
    subscriptions++;
    return events.stream;
  }

  @override
  Future<void> dispose(int viewId) async {
    disposals++;
  }
}

void main() {
  late FakePlatform fake;
  final original = Video360Platform.instance;
  setUp(() => Video360Platform.instance = fake = FakePlatform());
  tearDown(() async {
    Video360Platform.instance = original;
    await fake.events.close();
  });

  testWidgets(
    'controller switches orientation and ignores requests after disposal',
    (tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemChrome.setPreferredOrientations') {
            fake.calls.add(call.arguments.first as String);
          }
          return null;
        },
      );
      fake.ready.complete();
      final controller = Video360Controller(id: 9);
      await controller.setOrientation(Video360Orientation.landscape);
      await controller.setOrientation(Video360Orientation.portrait);
      await controller.dispose();
      await controller.setOrientation(Video360Orientation.landscape);
      expect(fake.calls, [
        'DeviceOrientation.landscapeLeft',
        'DeviceOrientation.portraitUp',
      ]);
    },
  );

  test('disposing during init cannot start a late subscription', () async {
    final controller = Video360Controller(
      id: 1,
      onPlayInfo: (_) => fail('late event'),
    );
    await controller.dispose();
    fake.ready.complete();
    await Future<void>.delayed(Duration.zero);
    await controller.dispose();
    expect(fake.disposals, 1);
    expect(fake.subscriptions, 0);
  });

  test(
    'only subscribes on demand and never duplicates after reinitialization',
    () async {
      fake.ready.complete();
      final controller = Video360Controller(id: 1);
      await Future<void>.delayed(Duration.zero);
      expect(fake.subscriptions, 0);
      var count = 0;
      controller.updateCallback((_) => count++);
      await controller.init('new', 1, 1, true);
      expect(fake.subscriptions, 1);
      final event = Video360PlayInfo(duration: 10, total: 100, isPlaying: true);
      fake.events.add(event);
      controller.updateCallback(null);
      expect(fake.events.hasListener, isFalse);
      controller.updateCallback((_) => count += 2);
      fake.events.add(event);
      await controller.dispose();
      fake.events.add(event);
      expect(count, 3);
      expect(fake.events.hasListener, isFalse);
    },
  );
}
