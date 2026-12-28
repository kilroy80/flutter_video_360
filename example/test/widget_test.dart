import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_360_example/main.dart';

void main() {
  testWidgets('player controls fit portrait and landscape', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final size in [const Size(320, 640), const Size(640, 320)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(const MaterialApp(home: MyApp()));
      expect(find.byTooltip('Play'), findsOneWidget);
      expect(find.text('0:00 / 0:00'), findsOneWidget);
      expect(
        find.byTooltip(
          size.width > size.height ? 'Exit full screen' : 'Full screen',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Enable loop'));
      await tester.pump();
      expect(find.byTooltip('Disable loop'), findsOneWidget);
      await tester.tap(find.byTooltip('Disable loop'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });
}
