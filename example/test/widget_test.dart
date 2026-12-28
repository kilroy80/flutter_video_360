import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_360_example/main.dart';

void main() {
  testWidgets('shows playback controls and initial progress', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MyApp()));
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('0 / 0'), findsOneWidget);
  });
}
