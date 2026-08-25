import 'package:flutter_test/flutter_test.dart';

import 'package:speakup/app.dart';

void main() {
  testWidgets('App boots and shows the splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const SpeakUpApp());
    await tester.pump();

    expect(find.text('SpeakUp'), findsOneWidget);
    expect(find.text('Dari takut jadi berani ngomong'), findsOneWidget);

    // Advance past the splash auto-navigate timer so no Timer is left
    // pending when the test tears down.
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 400));
  });
}
