import 'package:flutter/material.dart';

/// CutPro design tokens.
/// Every screen should read colors/sizes from here instead of hard-coding
/// Color(0xFF...) values, so the whole app keeps one consistent look.
class CP {
  CP._();

  // ---- Background layers (darkest -> lightest) ----
  static const Color bg = Color(0xFF0A0B0E); // app background
  static const Color panel = Color(0xFF111319); // side panels, toolbars
  static const Color surface = Color(0xFF14161D); // cards, inputs
  static const Color surfaceHigh = Color(0xFF1C2230); // hovered / selected
  static const Color border = Color(0x1FFFFFFF); // 12% white
  static const Color borderStrong = Color(0x3DFFFFFF); // 24% white

  // ---- Brand / accents ----
  static const Color primary = Color(0xFF22D3EE); // cyan: main actions
  static const Color secondary = Color(0xFF00E5A8); // green: success, playhead
  static const Color accentViolet = Color(0xFF7C3AED); // text/effect clips
  static const Color danger = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);

  // ---- Text ----
  static const Color textHigh = Color(0xFFFFFFFF);
  static const Color textMed = Color(0xB3FFFFFF); // 70%
  static const Color textLow = Color(0x80FFFFFF); // 50%

  // ---- Timeline clip colors per type ----
  static const Color clipVideo = Color(0xFF0E7490);
  static const Color clipAudio = Color(0xFF047857);
  static const Color clipText = Color(0xFF6D28D9);
  static const Color clipOverlay = Color(0xFFB45309);

  // ---- Spacing & radius ----
  static const double radiusS = 8;
  static const double radiusM = 12;
  static const double radiusL = 16;
  static const double gap = 12;

  // ---- Gradient used for logo / primary hero elements ----
  static const LinearGradient brandGradient = LinearGradient(
    colors: [primary, secondary],
  );

  /// Material 3 dark theme built from the tokens above.
  static ThemeData get theme {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: primary,
      onPrimary: Colors.black,
      secondary: secondary,
      onSecondary: Colors.black,
      surface: surface,
      onSurface: textHigh,
      error: danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      canvasColor: panel,
      dividerColor: border,
      appBarTheme: const AppBarTheme(
        backgroundColor: panel,
        foregroundColor: textHigh,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusM),
          side: const BorderSide(color: border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusM),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textHigh,
          side: const BorderSide(color: borderStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusM),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusM),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusM),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusM),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: primary,
        thumbColor: primary,
        inactiveTrackColor: Color(0x33FFFFFF),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected) ? primary : textLow,
        ),
        trackColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected)
              ? primary.withValues(alpha: 0.35)
              : surfaceHigh,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceHigh,
        contentTextStyle: const TextStyle(color: textHigh),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusM),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusL),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusL)),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: surfaceHigh,
          borderRadius: BorderRadius.circular(radiusS),
        ),
        textStyle: const TextStyle(color: textHigh, fontSize: 12),
      ),
    );
  }
}
