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
    bool loop,
  ) {
    sources.add(url);
    loads.add(loop);
    return ready.future;
  }

  final sources = <String>[];
  final loads = <bool>[];

  @override
  Future<void> play(int viewId) async => calls.add('play');

  @override
  Future<void> stop(int viewId) async => calls.add('stop');

  @override
  Future<void> setUseSensor(int viewId, bool enabled) async =>
      calls.add('sensor $viewId $enabled');

  @override
  Future<void> setLoop(int viewId, bool enabled) async =>
      calls.add('loop $enabled');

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

  test('sensor settings are independent and survive source changes', () async {
    final first = Video360Controller(id: 1, useSensor: false);
    final second = Video360Controller(id: 2);
    fake.ready.complete();
    expect(first.useSensor, isFalse);
    expect(second.useSensor, isTrue);
    await second.setUseSensor(false);
    await first.setUseSensor(true);
    expect(fake.loads.length, 2);
    await second.init('next', 10, 20, false);
    expect(first.useSensor, isTrue);
    expect(second.useSensor, isFalse);
    await second.dispose();
    await second.setUseSensor(true);
    expect(fake.calls, ['sensor 1 false', 'sensor 2 false', 'sensor 1 true']);
    await first.dispose();
  });

  test(
    'rebuilding with equivalent sources preserves source identity by value',
    () {
      Video360View view(Video360Source source) =>
          Video360View(source: source, onVideo360ViewCreated: (_) {});
      const path = '/videos/360.mp4';
      final first = view(Video360FileUri(path));
      final rebuilt = view(Video360FileUri(path));
      expect(first.source, rebuilt.source);
      expect(first.source.hashCode, rebuilt.source.hashCode);
      expect(first.source, isNot(view(const Video360WebUri(path)).source));
      expect(
        first.source,
        isNot(view(const Video360FileUri('/videos/other.mp4')).source),
      );
      expect(const Video360WebUri(path).location, path);
      expect(const Video360FileUri(path).location, 'file:///videos/360.mp4');
    },
  );

  test('asset keys follow Flutter encoding and reject invalid paths', () {
    const asset = Video360AssetUri('assets/blue_360.mp4');
    expect(asset.location, 'flutter-asset:assets/blue_360.mp4');
    expect(
      const Video360AssetUri('assets/test clip.mp4').location,
      'flutter-asset:assets/test%20clip.mp4',
    );
    expect(asset, isNot(const Video360WebUri('assets/blue_360.mp4')));
    for (final key in [
      '',
      '/movie.mp4',
      '../movie.mp4',
      'https://example.org/a.mp4',
    ]) {
      expect(Video360AssetUri(key).checkSupported, throwsArgumentError);
    }
  });

  test('one source handles URL, file, content URI and clearing', () async {
    fake.ready.complete();
    final controller = Video360Controller(
      id: 5,
      source: const Video360WebUri('https://example.org/a.mp4'),
    );
    await controller.load(
      source: const Video360FileUri('/tmp/file.mp4'),
      loop: true,
      useSensor: false,
    );
    expect(controller.source, const Video360FileUri('/tmp/file.mp4'));
    await controller.load(
      source: const Video360FileUri('content://media/42'),
      autoPlay: true,
    );
    expect(controller.source, const Video360FileUri('content://media/42'));
    expect(controller.useSensor, isFalse);
    expect(controller.loop, isTrue);
    await controller.load(source: null, autoPlay: true);
    expect(controller.source, isNull);
    expect(fake.sources, [
      'https://example.org/a.mp4',
      'file:///tmp/file.mp4',
      'content://media/42',
      '',
    ]);
    expect(fake.calls, ['sensor 5 false', 'play']);
    await controller.dispose();
  });

  test('loadFile replaces a stream and keeps view settings', () async {
    final controller = Video360Controller(
      id: 2,
      source: const Video360WebUri('https://example.org/a.mp4'),
      loop: true,
      useSensor: false,
    );
    fake.ready.complete();
    await controller.loadFile('/tmp/서울 360.mp4', autoPlay: true);
    expect(Uri.parse(fake.sources.last).toFilePath(), '/tmp/서울 360.mp4');
    expect(fake.loads, [true, true]);
    expect(fake.calls, ['sensor 2 false', 'play']);
    await controller.dispose();
    await controller.loadFile('/tmp/ignored.mp4');
    expect(fake.sources.length, 2);
  });

  test('defaults to manual playback and plays once', () async {
    final controller = Video360Controller(
      id: 1,
      source: const Video360WebUri('video'),
    );
    fake.ready.complete();
    await Future<void>.delayed(Duration.zero);
    expect(fake.loads, [false]);
    expect(fake.calls, isEmpty);
    await controller.dispose();
  });

  test(
    'autoPlay waits for initialization and loop changes do not reload',
    () async {
      final controller = Video360Controller(
        id: 1,
        source: const Video360WebUri('video'),
        autoPlay: true,
        loop: true,
      );
      expect(fake.calls, isEmpty);
      fake.ready.complete();
      await Future<void>.delayed(Duration.zero);
      await controller.setLoop(false);
      expect(controller.loop, isFalse);
      expect(fake.loads, [true]);
      expect(fake.calls, ['play', 'loop false']);
      await controller.init('next', 10, 20, false, autoPlay: true);
      expect(fake.calls.last, 'play');
      await controller.dispose();
    },
  );

  test('stop while loading cancels pending autoPlay', () async {
    final controller = Video360Controller(
      id: 1,
      source: const Video360WebUri('video'),
      autoPlay: true,
    );
    await controller.stop();
    fake.ready.complete();
    await Future<void>.delayed(Duration.zero);
    expect(fake.calls, ['stop']);
    await controller.dispose();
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
