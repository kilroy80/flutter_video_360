import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_360/video_360.dart';
import 'package:video_360_example/main.dart' as app;

// Six seconds of blue frames, generated with ffmpeg for the example only.
const asset = 'assets/blue_360.mp4';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('plays a bundled asset, raw path and encoded file URI', (
    tester,
  ) async {
    final dir = await Directory.systemTemp.createTemp('video360-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/서울 360 #1 100%.mp4');
    final data = await rootBundle.load(asset);
    await file.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
    Video360Controller? controller;

    Future<void> verifyPlayback(String label) async {
      for (var i = 0; i < 150; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        final player = controller;
        if (player == null || !await player.isPlaying()) continue;
        final duration = await player.getDuration();
        final start = await player.getCurrentPosition();
        await tester.pump(const Duration(milliseconds: 500));
        final end = await player.getCurrentPosition();
        if (duration < 5900 || end <= start) continue;
        debugPrint('$label duration=$duration position=$start -> $end');
        await player.stop();
        expect(await player.isPlaying(), isFalse);
        return;
      }
      fail(
        'No playback for $label (duration ${await controller?.getDuration()})',
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Video360View(
          source: const Video360AssetUri(asset),
          useSensor: false,
          autoPlay: true,
          onVideo360ViewCreated: (value) => controller = value,
        ),
      ),
    );
    await verifyPlayback('bundled asset');
    await controller!.load(source: Video360FileUri(file.path), autoPlay: true);
    await verifyPlayback('absolute path');
    await controller!.load(source: null);
    expect(await controller!.getDuration(), 0);
    await controller!.load(
      source: Video360FileUri(file.uri.toString()),
      autoPlay: true,
    );
    await verifyPlayback('encoded file URI');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('play resumes a pause but restarts a finished video', (
    tester,
  ) async {
    Video360Controller? controller;
    Video360PlayInfo? info;
    Future<void> waitFor(
      String step,
      bool Function(Video360PlayInfo) check,
    ) async {
      for (var i = 0; i < 200; i++) {
        await tester.pump(const Duration(milliseconds: 150));
        final state = info;
        if (state != null && check(state)) return;
      }
      fail('Timed out waiting for $step. Last state: $info');
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Video360View(
          source: const Video360AssetUri(asset),
          useSensor: false,
          autoPlay: true,
          loop: false,
          onVideo360ViewCreated: (value) => controller = value,
          onPlayInfo: (value) => info = value,
        ),
      ),
    );
    await waitFor(
      'playback',
      (s) => s.isPlaying && s.total > 5000 && s.duration >= 1200,
    );
    final player = controller!;
    await player.stop();
    await waitFor('pause', (s) => !s.isPlaying);
    final pausedAt = await player.getCurrentPosition();
    await player.play();
    await waitFor('resume', (s) => s.isPlaying);
    expect(await player.getCurrentPosition(), greaterThanOrEqualTo(pausedAt));

    final length = await player.getDuration();
    await player.jumpTo(length - 2000.0);
    await waitFor('end', (s) => !s.isPlaying && s.duration >= length - 250);
    await tester.pump(const Duration(milliseconds: 500));
    expect(await player.isPlaying(), isFalse);
    await player.play();
    await waitFor(
      'replay',
      (s) => s.isPlaying && s.duration > 0 && s.duration < 3000,
    );
  });

  testWidgets('enter and exit landscape without turning the phone', (
    tester,
  ) async {
    await app.main();
    await tester.pumpAndSettle();
    final video = find.byType(Video360View);
    final state = tester.state(video);
    for (final landscape in [true, false]) {
      await tester.tap(
        find.byTooltip(landscape ? 'Full screen' : 'Exit full screen'),
      );
      for (var i = 0; i < 50; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        final size = tester.getSize(video);
        if ((size.width > size.height) == landscape) break;
      }
      final size = tester.getSize(video);
      expect(size.width > size.height, landscape);
      expect(tester.state(video), same(state));
    }
  });
}
