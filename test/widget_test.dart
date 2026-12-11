import 'package:flutter_test/flutter_test.dart';
import 'package:constellation/app/app.dart';

import 'helpers/fake_dashboard_services.dart';

Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
  const timeout = Duration(seconds: 15);
  const interval = Duration(milliseconds: 100);

  var elapsed = Duration.zero;

  while (finder.evaluate().isEmpty && elapsed < timeout) {
    await tester.pump(interval);
    elapsed += interval;
  }
}

ConstellationApp createTestApp() {
  return ConstellationApp(
    locationPermissionRequester: () async => true,
    networkService: FakeNetworkInfoService(),
    connectivityService: FakeConnectivityService(),
    internetService: FakeInternetService(),
    latencyService: FakeLatencyService(),
  );
}

void main() {
  testWidgets('Constellation app displays its dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(createTestApp());

    // Verify that the initial loading screen appears.
    expect(find.text('Preparing your network dashboard...'), findsOneWidget);

    // Wait for the initial network information request to finish.
    await pumpUntilFound(tester, find.text('Your network at a glance'));

    expect(find.text('Your network at a glance'), findsOneWidget);
    expect(find.text('Wi-Fi network'), findsOneWidget);
    expect(find.text('Devices'), findsWidgets);
  });

  testWidgets('Bottom navigation switches between screens', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(createTestApp());

    await tester.tap(find.text('Devices').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Local network devices'), findsOneWidget);
  });
}
