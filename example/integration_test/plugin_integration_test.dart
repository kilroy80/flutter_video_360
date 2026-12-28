import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:video_360/video_360.dart';
import 'package:video_360_example/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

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
