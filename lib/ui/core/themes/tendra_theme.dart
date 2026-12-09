import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_motion.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';

/// Font family names. They must match the `family:` entries in pubspec.yaml.
abstract final class TendraFonts {
  static const serif = 'DMSerifDisplay'; // numerals and headings
  static const sans = 'Manrope'; // all interface text
}

/// Tendra's type styles ("The Growing Notebook").
///
/// `height` is the line height divided by the font size, so 36/42 in Figma
/// becomes `fontSize: 36, height: 42 / 36`.
///
/// The smallest text in the app is [caption] (12.5). Never go below it.
abstract final class TendraText {
  // ---- Serif (DM Serif Display) ----

  /// The one big number on a screen, e.g. minutes studied today.
  static const numeralXL = TextStyle(
    fontFamily: TendraFonts.serif,
    fontSize: 64,
    height: 1,
    letterSpacing: -1.28, // -2%
    color: TendraColors.ink,
  );

  /// Countdown numbers, e.g. "8" days to go.
  static const numeralL = TextStyle(
    fontFamily: TendraFonts.serif,
    fontSize: 44,
    height: 48 / 44,
    letterSpacing: -0.44, // -1%
    color: TendraColors.ink,
  );

  /// Screen headline, e.g. "Nothing to plan yet".
  static const headline = TextStyle(
    fontFamily: TendraFonts.serif,
    fontSize: 36,
    height: 42 / 36,
    letterSpacing: -0.36, // -1%
    color: TendraColors.ink,
  );

  /// Section heading inside a screen.
  static const section = TextStyle(
    fontFamily: TendraFonts.serif,
    fontSize: 24,
    height: 30 / 24,
    color: TendraColors.ink,
  );

  /// Pip's lines. They only state facts from the plan.
  static const pipVoice = TextStyle(
    fontFamily: TendraFonts.serif,
    fontStyle: FontStyle.italic,
    fontSize: 18,
    height: 26 / 18,
    color: TendraColors.ink,
  );

  // ---- Sans (Manrope) ----

  /// Row titles, e.g. a topic name.
  static const titleS = TextStyle(
    fontFamily: TendraFonts.sans,
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w700,
    color: TendraColors.ink,
  );

  static const body = TextStyle(
    fontFamily: TendraFonts.sans,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    color: TendraColors.body,
  );

  static const bodyS = TextStyle(
    fontFamily: TendraFonts.sans,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    color: TendraColors.body,
  );

  /// Status words and small labels.
  static const label = TextStyle(
    fontFamily: TendraFonts.sans,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: TendraColors.ink,
  );

  /// Small spaced capitals above a title, e.g. "ADAPTIVE STUDY PLANNING"
  /// on Welcome or "SIGN IN" on the auth screens.
  static const overline = TextStyle(
    fontFamily: TendraFonts.sans,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.2,
    color: TendraColors.muted,
  );

  /// The smallest text allowed.
  static const caption = TextStyle(
    fontFamily: TendraFonts.sans,
    fontSize: 12.5,
    height: 18 / 12.5,
    fontWeight: FontWeight.w500,
    color: TendraColors.muted,
  );

  static const navLabel = TextStyle(
    fontFamily: TendraFonts.sans,
    fontSize: 12.5,
    height: 16 / 12.5,
    fontWeight: FontWeight.w600,
    color: TendraColors.muted,
  );

  /// Text inside buttons.
  static const button = TextStyle(
    fontFamily: TendraFonts.sans,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w700,
  );

  // ---- Older names ----
  // Screens built before the redesign still use these three. They now point
  // at the new styles. Each screen moves to the names above when it is
  // rebuilt, and then these can be deleted.

  /// Old small uppercase label. Raised to 12.5 to respect the text floor.
  static const eyebrow = TextStyle(
    fontFamily: TendraFonts.sans,
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.4,
    color: TendraColors.muted,
  );

  /// Old large serif title. Same as [headline].
  static const display = headline;

  /// Old serif title. Same as [section].
  static const title = section;
}

/// Builds the app-wide Material theme.
///
/// [accent] colours buttons and progress fills only. It never changes status
/// colours, scheduling, data or progress.
ThemeData buildTendraTheme({TendraAccent accent = TendraAccent.forest}) {
  final scheme = ColorScheme(
    brightness: Brightness.light,
    primary: accent.color,
    onPrimary: TendraColors.onDark,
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

  const inputRadius = BorderRadius.all(Radius.circular(TendraRadius.input));

  return base.copyWith(
    // Every pushed screen fades through and rises a little, like the
    // signed-out screens (TendraMotion).
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: TendraPageTransitionsBuilder(),
        TargetPlatform.iOS: TendraPageTransitionsBuilder(),
        TargetPlatform.fuchsia: TendraPageTransitionsBuilder(),
        TargetPlatform.linux: TendraPageTransitionsBuilder(),
        TargetPlatform.macOS: TendraPageTransitionsBuilder(),
        TargetPlatform.windows: TendraPageTransitionsBuilder(),
      },
    ),
    textTheme: base.textTheme
        .apply(bodyColor: TendraColors.body, displayColor: TendraColors.ink)
        .copyWith(
          headlineLarge: TendraText.headline,
          headlineMedium: TendraText.section,
          titleMedium: TendraText.titleS,
          bodyLarge: TendraText.body,
          bodyMedium: TendraText.bodyS,
          bodySmall: TendraText.caption,
          labelLarge: TendraText.label,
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
    // Text fields (Figma "Text field"): a surface box with a hairline, 52
    // high with one line of text. An error is a thicker red border plus a
    // message under the field, so colour is never the only signal.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: TendraColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: TendraText.body.copyWith(color: TendraColors.muted),
      // Leading icons (mail, lock) follow the field's state: forest while
      // typing, red with an error. The error message still says what's
      // wrong, so colour is never the only signal.
      prefixIconColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.error)) return TendraColors.error;
        if (states.contains(WidgetState.focused)) return TendraColors.forest;
        return TendraColors.muted;
      }),
      helperStyle: TendraText.caption,
      helperMaxLines: 3,
      errorStyle: TendraText.caption.copyWith(color: TendraColors.error),
      errorMaxLines: 3,
      border: const OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: TendraColors.line),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: TendraColors.line),
      ),
      disabledBorder: const OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: TendraColors.line),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: TendraColors.forest, width: 1.5),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: TendraColors.error, width: 2),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: TendraColors.error, width: 2),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: TendraColors.surface,
      showDragHandle: true,
      dragHandleColor: TendraColors.bark,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(TendraRadius.sheet),
        ),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: TendraColors.forest,
      elevation: 0,
    ),
  );
}
