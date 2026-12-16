import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const Color gold = Color(0xFFD9BC82);
  static const Color navy = Color(0xFF26345C);
  static const String serif = 'Marcellus';

  static ThemeData get lightTheme => _build(Brightness.light);
  static ThemeData get darkTheme => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    Color pick(int light, int night) => Color(dark ? night : light);
    final background = pick(0xFFF3F4F7, 0xFF0B0F1A);
    final surface = pick(0xFFFFFFFF, 0xFF131929);
    final line = pick(0xFFE1E4EC, 0xFF252D42);
    final scheme = ColorScheme.fromSeed(seedColor: navy, brightness: brightness)
        .copyWith(
          primary: pick(0xFF26345C, 0xFFD9BC82),
          onPrimary: pick(0xFFFFFFFF, 0xFF221A08),
          primaryContainer: pick(0xFFE4E8F4, 0xFF2F2A1F),
          onPrimaryContainer: pick(0xFF1A2442, 0xFFF1DDB1),
          secondary: pick(0xFF8A6B2E, 0xFF9FB0DC),
          secondaryContainer: pick(0xFFE4E8F4, 0xFF252E48),
          onSecondaryContainer: pick(0xFF1A2442, 0xFFE3E8F8),
          tertiary: pick(0xFF1F7A6D, 0xFF7FCFBE),
          tertiaryContainer: pick(0xFFDDF0EC, 0xFF16332F),
          onTertiaryContainer: pick(0xFF0C3B34, 0xFFC4EFE6),
          surface: surface,
          onSurface: pick(0xFF151A2B, 0xFFECEEF5),
          onSurfaceVariant: pick(0xFF5D6479, 0xFF9AA2B8),
          surfaceContainer: surface,
          surfaceContainerHigh: surface,
          surfaceContainerHighest: pick(0xFFEBEDF3, 0xFF1D2438),
          outline: pick(0xFFB9BFCE, 0xFF414B68),
          outlineVariant: line,
        );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Manrope',
    );
    TextStyle? title(TextStyle? style) => style?.copyWith(
      fontFamily: serif,
      fontWeight: FontWeight.w400,
    );
    final text = base.textTheme.copyWith(
      headlineMedium: title(base.textTheme.headlineMedium),
      headlineSmall: title(base.textTheme.headlineSmall),
      titleLarge: title(base.textTheme.titleLarge),
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    const buttonText = TextStyle(
      fontFamily: 'Manrope',
      fontWeight: FontWeight.w600,
      fontSize: 14,
    );
    OutlineInputBorder input(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color),
    );

    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surface,
        margin: const EdgeInsets.symmetric(vertical: 5),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: line),
        ),
      ),
      dividerTheme: DividerThemeData(color: line),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: buttonShape,
          side: BorderSide(color: scheme.outline),
          textStyle: buttonText,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: buttonShape,
          side: BorderSide(color: line),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: surface,
        border: input(line),
        enabledBorder: input(line),
        focusedBorder: input(scheme.primary),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
