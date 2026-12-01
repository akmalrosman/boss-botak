import 'package:flutter/material.dart';

/// Brand colours taken from Boss Botak's promotional poster:
/// banana-leaf green, sunny yellow and chilli orange.
class BrandColors {
  BrandColors._();

  static const Color leafGreen = Color(0xFF1F5C30);
  static const Color freshGreen = Color(0xFF1E7B3A);
  static const Color sunYellow = Color(0xFFFFCB2E);
  static const Color chilli = Color(0xFFC2410C);
  static const Color onSunYellow = Color(0xFF1B2A12);

  /// Semantic colours used for status chips.
  static const Color success = Color(0xFF1B7F3B);
  static const Color warning = Color(0xFFB45309);
}

/// Shared shape sizes so every screen uses the same rounding.
class Radii {
  Radii._();
  static const double card = 20;
  static const double field = 16;
  static const double sheet = 28;
}

/// Soft drop shadow used for cards and floating bars (modern "lifted" look).
List<BoxShadow> softShadow(BuildContext context, {double strength = 1}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return [
    BoxShadow(
      color: Colors.black.withValues(alpha: (dark ? 0.35 : 0.07) * strength),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];
}

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final light = brightness == Brightness.light;
    var scheme = ColorScheme.fromSeed(
      seedColor: BrandColors.freshGreen,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    if (light) {
      // Warm off-white page with pure white cards, like most food apps.
      scheme = scheme.copyWith(
        surface: const Color(0xFFF7F6F2),
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: const Color(0xFFFFFFFF),
        surfaceContainer: const Color(0xFFF1F0EB),
        surfaceContainerHigh: const Color(0xFFECEBE5),
        surfaceContainerHighest: const Color(0xFFE5E4DE),
      );
    }

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      visualDensity: VisualDensity.standard,
      scaffoldBackgroundColor: scheme.surface,
    );
    final text = base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    TextStyle? bold(TextStyle? s, [FontWeight w = FontWeight.w800]) =>
        s?.copyWith(fontWeight: w, letterSpacing: -0.2);

    final pill = const StadiumBorder();

    return base.copyWith(
      textTheme: text.copyWith(
        displaySmall: bold(text.displaySmall, FontWeight.w900),
        headlineMedium: bold(text.headlineMedium, FontWeight.w900),
        headlineSmall: bold(text.headlineSmall, FontWeight.w900),
        titleLarge: bold(text.titleLarge),
        titleMedium: bold(text.titleMedium, FontWeight.w700),
        titleSmall: bold(text.titleSmall, FontWeight.w700),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: bold(text.titleLarge, FontWeight.w900),
      ),
      cardTheme: CardThemeData(
        elevation: light ? 2 : 0,
        shadowColor: Colors.black.withValues(alpha: 0.25),
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        color: light ? Colors.white : scheme.surfaceContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card)),
        clipBehavior: Clip.antiAlias,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: light ? Colors.white : scheme.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.field),
          borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.field),
          borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.field),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: pill,
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: pill,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(textStyle: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(minimumSize: const Size(0, 44)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: pill,
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: light ? Colors.white : scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: light ? Colors.white : scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.sheet)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        backgroundColor: light ? Colors.white : scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: Colors.black26,
        indicatorColor: scheme.primaryContainer,
        // Icon colour must contrast with the indicator pill.
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? scheme.onPrimaryContainer
                  : scheme.onSurfaceVariant,
            )),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
            )),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: light ? Colors.white : scheme.surfaceContainer,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.onPrimaryContainer),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
