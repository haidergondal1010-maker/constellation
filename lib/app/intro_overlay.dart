import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

bool _welcomed = false;

class IntroOverlay extends StatefulWidget {
  const IntroOverlay({super.key});

  @override
  State<IntroOverlay> createState() => _IntroOverlayState();
}

class _IntroOverlayState extends State<IntroOverlay> {
  static const _key = 'constellation_intro_seen';
  static const _pages = [
    (
      Icons.dashboard_outlined,
      'Dashboard',
      'See your Wi-Fi name, connection status, IP addresses, latency and internet speed. Run a speed test from here.',
    ),
    (
      Icons.devices_outlined,
      'Devices',
      'Scan your Wi-Fi to find connected devices. Rename them, mark favourites, view them as a map and check their history.',
    ),
    (
      Icons.wifi_outlined,
      'Network',
      "Watch this phone's live traffic and connection quality, including jitter and failed probes.",
    ),
    (
      Icons.settings_outlined,
      'Settings',
      'Choose a theme, schedule speed tests and device scans, and turn on background monitoring or notification shortcuts.',
    ),
  ];

  final _controller = PageController();
  int _index = 0;
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted && !(prefs.getBool(_key) ?? false)) {
        setState(() => _show = true);
      }
    } catch (error) {
      debugPrint('Could not read intro state: $error');
    }
  }

  Future<void> _finish() async {
    setState(() => _show = false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final last = _index == _pages.length - 1;

    if (!_welcomed) {
      return Material(
        color: theme.scaffoldBackgroundColor,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Image.asset(
                    'assets/icon/constellation_foreground.png',
                    width: 140,
                    height: 140,
                    color: colors.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Welcome to Constellation',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'See and monitor your local network.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  FilledButton(
                    onPressed: () => setState(() => _welcomed = true),
                    child: const Text('Show me around'),
                  ),
                  TextButton(onPressed: _finish, child: const Text('Skip')),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: _finish, child: const Text('Skip')),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _index = i),
                children: [
                  for (final (icon, title, body) in _pages)
                    Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          children: [
                            Icon(icon, size: 72, color: colors.primary),
                            const SizedBox(height: 24),
                            Text(title, style: theme.textTheme.headlineMedium),
                            const SizedBox(height: 12),
                            Text(
                              body,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  Container(
                    width: i == _index ? 20 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i == _index
                          ? colors.primary
                          : colors.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: last
                      ? _finish
                      : () => _controller.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        ),
                  child: Text(last ? 'Get started' : 'Next'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
