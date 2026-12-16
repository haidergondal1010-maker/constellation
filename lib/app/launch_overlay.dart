import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

class LaunchOverlay extends StatefulWidget {
  final bool ready;
  final VoidCallback onDone;
  const LaunchOverlay({super.key, required this.ready, required this.onDone});

  @override
  State<LaunchOverlay> createState() => _LaunchOverlayState();
}

class _LaunchOverlayState extends State<LaunchOverlay>
    with TickerProviderStateMixin {
  static const _logo = AssetImage('assets/icon/constellation_foreground.png');
  static const _gold = Color(0xFFD9BC82);

  late final _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
    animationBehavior: AnimationBehavior.preserve,
  );
  late final _exit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    await precacheImage(_logo, context);
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
    await Future.delayed(const Duration(milliseconds: 150));
    if (!mounted) return;
    await _intro.forward();
    _tryExit();
  }

  @override
  void didUpdateWidget(LaunchOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    _tryExit();
  }

  Future<void> _tryExit() async {
    if (!widget.ready || !_intro.isCompleted) return;
    if (_exit.isAnimating || _exit.isCompleted) return;
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted || _exit.isAnimating) return;
    await _exit.forward();
    widget.onDone();
  }

  @override
  void dispose() {
    _intro.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final landscape = media.orientation == Orientation.landscape;

    // Where the logo lands: the top bar, or the side rail in landscape.
    final target = landscape
        ? Rect.fromCenter(
            center: Offset(media.padding.left + 34, media.padding.top + 33),
            width: 42,
            height: 42,
          )
        : Rect.fromCenter(
            center: Offset(size.width / 2, media.padding.top + 32),
            width: 40,
            height: 40,
          );
    final primary = Theme.of(context).colorScheme.primary;

    return AnimatedBuilder(
      animation: Listenable.merge([_intro, _exit]),
      builder: (context, _) {
        final intro = Curves.easeInOutCubic.transform(_intro.value);
        final fly = Curves.easeInOutCubic.transform(_exit.value);
        final textFade =
            intro * (1 - const Interval(0, 0.3).transform(_exit.value));

        final start = Rect.fromCenter(
          center: size.center(Offset(0, -60 * intro)),
          width: lerpDouble(192, 134, intro)!,
          height: lerpDouble(192, 134, intro)!,
        );

        return Material(
          type: MaterialType.transparency,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Opacity(
                opacity: 1 - const Interval(0.2, 0.9).transform(_exit.value),
                child: const ColoredBox(color: Color(0xFF101827)),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: size.height / 2 + 40,
                child: Opacity(
                  opacity: textFade,
                  child: const Column(
                    children: [
                      Text(
                        'Preparing your network dashboard...',
                        style: TextStyle(color: Colors.white70),
                      ),
                      SizedBox(height: 20),
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _gold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned.fromRect(
                rect: Rect.lerp(start, target, fly)!,
                child: Image(
                  image: _logo,
                  color: Color.lerp(_gold, primary, fly),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
