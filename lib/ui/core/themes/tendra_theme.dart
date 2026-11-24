import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';

/// Font family names. They must match the `family:` entries in pubspec.yaml.
abstract final class TendraFonts {
  static const serif = 'DMSerifDisplay'; // selected headings
  static const sans = 'Manrope'; // all interface text
}

/// Text styles that Material's TextTheme doesn't cover well.
abstract final class TendraText {
  /// Small uppercase label shown above titles, e.g. "YOUR PLAN".
  static const eyebrow = TextStyle(
    fontFamily: TendraFonts.sans,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.6,
    color: TendraColors.muted,
  );

  /// Large serif screen title, e.g. "Good morning, Maya."
  static const display = TextStyle(
    fontFamily: TendraFonts.serif,
    fontSize: 32,
    height: 1.15,
    color: TendraColors.ink,
  );

  /// Serif title used in app bars and section headings.
  static const title = TextStyle(
    fontFamily: TendraFonts.serif,
    fontSize: 24,
    height: 1.2,
    color: TendraColors.ink,
  );
}

/// Builds the app-wide Material theme for the default "Tendra Garden" look.
ThemeData buildTendraTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: TendraColors.forest,
    onPrimary: TendraColors.surface,
    secondary: TendraColors.sage,
    onSecondary: TendraColors.surface,
    tertiary: TendraColors.sunlight,
    onTertiary: TendraColors.forest,
    error: TendraColors.error,
    onError: Colors.white,
    surface: TendraColors.surface,
    onSurface: TendraColors.body,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: TendraFonts.sans,
    scaffoldBackgroundColor: TendraColors.ivory,
  );

  return base.copyWith(
    textTheme: base.textTheme
        .apply(bodyColor: TendraColors.body, displayColor: TendraColors.ink)
        .copyWith(
          headlineLarge: TendraText.display,
          headlineMedium: TendraText.title,
          titleMedium: const TextStyle(
            fontFamily: TendraFonts.sans,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: TendraColors.ink,
          ),
          bodyMedium: const TextStyle(
            fontFamily: TendraFonts.sans,
            fontSize: 14,
            height: 1.45,
            color: TendraColors.body,
          ),
          bodySmall: const TextStyle(
            fontFamily: TendraFonts.sans,
            fontSize: 12,
            height: 1.4,
            color: TendraColors.muted,
          ),
        ),
    appBarTheme: const AppBarTheme(
      backgroundColor: TendraColors.ivory,
      foregroundColor: TendraColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    dividerTheme: const DividerThemeData(
      color: TendraColors.line,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: TendraColors.mint,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: TendraColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: TendraColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: TendraColors.forest, width: 1.5),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: TendraColors.surface,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: TendraColors.forest,
    ),
  );
}
