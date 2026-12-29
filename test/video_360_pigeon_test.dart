import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_360/src/video_360_api.g.dart';
import 'package:video_360/video_360.dart';
import 'package:video_360/video_360_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const prefix = 'dev.flutter.pigeon.video_360';

  test('HLS queries and Auto use the correct view channel', () async {
    const snapshot = BasicMessageChannel<Object?>(
      '$prefix.Video360Host.qualitySnapshot.34',
      Video360Host.pigeonChannelCodec,
    );
    const selection = BasicMessageChannel<Object?>(
      '$prefix.Video360Host.setQuality.34',
      Video360Host.pigeonChannelCodec,
    );
    final track = QualityTrack(
      id: 3,
      width: 2048,
      height: 1024,
      bitrate: 2000000,
    );
    final ids = <int?>[];
    messenger.setMockDecodedMessageHandler<Object?>(
      snapshot,
      (_) async => [
        QualitySnapshot(tracks: [track], current: track),
      ],
    );
    messenger.setMockDecodedMessageHandler<Object?>(selection, (message) async {
      ids.add((message as List).single as int?);
      return [null];
    });
    final platform = Video360Platform.instance;
    final state = await platform.qualitySnapshot(34);
    expect(state.tracks.single, state.current);
    expect(state.current?.height, 1024);
    await platform.setQuality(34, state.current?.id);
    await platform.setQuality(34, null);
    expect(ids, [3, null]);
  });

  test('native playback encodes local paths exactly once', () async {
    const channel = BasicMessageChannel<Object?>(
      '$prefix.Video360Host.initialize.7',
      Video360Host.pigeonChannelCodec,
    );
    final sources = <String>[];
    messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
      sources.add((message! as List<Object?>).first! as String);
      return [null];
    });
    const path = '/tmp/서울 360 #1?100%2F.mp4';
    const uris = [
      'file:///tmp/hello%20world.mp4',
      'content://media/external/video/media/42',
      'https://example.org/video.mp4?token=A%2FB',
      '',
    ];
    final controller = Video360Controller(
      id: 7,
      source: const Video360FileUri(path),
    );
    await controller.load(source: Video360FileUri(uris[0]));
    await controller.load(source: Video360FileUri(uris[1]));
    await controller.load(source: Video360WebUri(uris[2]));
    await controller.load(source: null);
    await controller.dispose();
    final file = Uri.parse(sources.first);
    expect(file.scheme, 'file');
    expect(file.toFilePath(windows: false), path);
    expect(sources.skip(1), uris);
  });

  test('Pigeon commands use the view suffix and typed snapshot', () async {
    const channel = BasicMessageChannel<Object?>(
      '$prefix.Video360Host.snapshot.12',
      Video360Host.pigeonChannelCodec,
    );
    messenger.setMockDecodedMessageHandler<Object?>(
      channel,
      (_) async => [Playback(position: 45, duration: 900, playing: true)],
    );
    final api = Video360Platform.instance;
    expect(await api.getCurrentPosition(12), 45);
    expect(await api.getDuration(12), 900);
    expect(await api.isPlaying(12), isTrue);
  });

  test(
    'host streams isolate views and subscriptions and drop duplicates',
    () async {
      const codec = Video360Host.pigeonChannelCodec;
      final subscriptions = <int, int>{};
      final cancelled = <int>[];
      final values = <int>[];
      for (final view in [1, 2]) {
        final channel = BasicMessageChannel<Object?>(
          '$prefix.Video360Host.playbackEvents.$view',
          codec,
        );
        messenger.setMockDecodedMessageHandler<Object?>(channel, (
          request,
        ) async {
          final args = request! as List<Object?>;
          final id = args[1]! as int;
          if (args.first == 'listen') {
            subscriptions[id] = view;
          } else {
            expect(args.first, 'cancel');
            expect(subscriptions[id], view);
            cancelled.add(id);
          }
          return [null];
        });
      }
      final listeners = [
        for (final view in [1, 2, 1])
          Video360Platform.instance
              .watch(view)
              .listen((info) => values.add(info.duration)),
      ];
      await Future<void>.delayed(Duration.zero);
      expect(subscriptions.values, [1, 2, 1]);
      final ids = subscriptions.keys.toList();
      Future<void> emit(int index, int position) async {
        final id = ids[index];
        await messenger.handlePlatformMessage(
          '$prefix.Video360Host.playbackEvents.${subscriptions[id]}.events',
          codec.encodeMessage([
            id,
            0,
            Playback(position: position, duration: 90, playing: true),
          ]),
          null,
        );
      }

      await emit(1, 20);
      await emit(1, 20);
      await emit(0, 10);
      await Future<void>.delayed(Duration.zero);
      await listeners.first.cancel();
      await emit(0, 99);
      await emit(2, 30);
      await Future<void>.delayed(Duration.zero);
      await listeners[1].cancel();
      await listeners[2].cancel();
      expect(values, [20, 10, 30]);
      expect(cancelled, ids);
    },
  );
}
