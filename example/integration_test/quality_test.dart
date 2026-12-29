import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform, kIsWeb;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_360/video_360.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('VIDEO_360_URL');
  testWidgets('select an HLS rendition, restore Auto and clear the source', (
    tester,
  ) async {
    Video360Controller? controller;
    List<Video360Quality> tracks = [];
    Video360Quality? current;
    await tester.pumpWidget(
      MaterialApp(
        home: Video360View(
          source: const Video360WebUri(url),
          autoPlay: true,
          onVideo360ViewCreated: (c) => controller = c,
          onQualityListChanged: (list) => tracks = list,
          onCurrentQualityChanged: (q) => current = q,
        ),
      ),
    );
    for (var i = 0; i < 200 && (tracks.length < 2 || current == null); i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final player = controller!;
    debugPrint(
      'Tracks ${tracks.map((t) => t.height)} current ${current?.height}',
    );
    expect(tracks.length, greaterThan(1));
    expect(current, isNotNull);
    expect(await player.getQualityList(), tracks);
    expect(player.qualityMode, Video360QualityMode.auto);
    final choice = tracks.firstWhere((q) => q.height != current?.height);
    await player.setQuality(choice);
    final ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    expect(
      player.qualityMode,
      ios ? Video360QualityMode.maximum : Video360QualityMode.fixed,
    );
    for (var i = 0; i < 100 && current?.height != choice.height; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    debugPrint(
      'Requested ${choice.height} actual ${(await player.getCurrentQuality())?.height}',
    );
    if (!ios) expect(current?.height, choice.height);
    await player.setQuality(null);
    expect(player.qualityMode, Video360QualityMode.auto);
    await player.load(source: null);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tracks, isEmpty);
    expect(current, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: url.isEmpty);
}
