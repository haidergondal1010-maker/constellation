
import 'package:flutter_test/flutter_test.dart';
import 'package:constellation/app/app.dart';

void main() {
  testWidgets('Constellation app displays its dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ConstellationApp());

    expect(find.text('Constellation'), findsOneWidget);
    expect(find.text('Your network at a glance'), findsOneWidget);
    expect(find.text('Wi-Fi network'), findsOneWidget);
    expect(find.text('Devices'), findsWidgets);
  });

  testWidgets('Bottom navigation switches between screens', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ConstellationApp());

    await tester.tap(find.text('Devices').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Local network devices'), findsOneWidget);
  });
}
