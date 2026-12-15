import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

Future<void> usePortraitLayout(WidgetTester tester) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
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
    await usePortraitLayout(tester);
    await tester.pumpWidget(createTestApp());

    // Verify that the initial loading screen appears.
    expect(find.text('Preparing your network dashboard...'), findsOneWidget);

    // Wait for the initial network information request to finish.
    await pumpUntilFound(tester, find.text('Your network at a glance'));

    expect(find.text('Your network at a glance'), findsOneWidget);
    expect(find.text('Wi-Fi network'), findsOneWidget);
  });

  testWidgets('Bottom navigation switches between screens', (
    WidgetTester tester,
  ) async {
    await usePortraitLayout(tester);
    await tester.pumpWidget(createTestApp());

    await pumpUntilFound(tester, find.text('Your network at a glance'));

    // Use the destination icon rather than its label. Navigation labels may
    // be hidden depending on the selected destination and layout.
    await tester.tap(find.byIcon(Icons.devices_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Local network devices'), findsOneWidget);
  });
}
