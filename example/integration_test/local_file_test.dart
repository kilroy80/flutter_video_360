import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_360/video_360.dart';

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
          source: const AssetUri(asset),
          useSensor: false,
          autoPlay: true,
          onVideo360ViewCreated: (value) => controller = value,
        ),
      ),
    );
    await verifyPlayback('bundled asset');
    await controller!.load(source: FileUri(file.path), autoPlay: true);
    await verifyPlayback('absolute path');
    await controller!.load(source: null);
    expect(await controller!.getDuration(), 0);
    await controller!.load(
      source: FileUri(file.uri.toString()),
      autoPlay: true,
    );
    await verifyPlayback('encoded file URI');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
