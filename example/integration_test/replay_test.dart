import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_360/video_360.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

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
          source: const WebUri(
            'https://naver.github.io/egjs-view360/pano/equirect/m3u8/equi.m3u8',
          ),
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
}
