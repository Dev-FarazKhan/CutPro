import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// CutPro design tokens.
/// Every screen should read colors/sizes from here instead of hard-coding
/// Color(0xFF...) values, so the whole app keeps one consistent look.
class CP {
  CP._();

  // ---- Background layers (darkest -> lightest) ----
  static const Color bg = Color(0xFF121212); // app background
  static const Color panel = Color(0xFF1A1A1A); // side panels, toolbars
  static const Color surface = Color(0xFF252525); // cards, inputs
  static const Color surfaceHigh = Color(0xFF3B3B3B); // hovered / selected
  static const Color border = Color(0xFF303030); // 12% white
  static const Color borderStrong = Color(0xFF474747); // 24% white

  // ---- Brand / accents ----
  static const Color action = Color(0xFF00C9DE);
  static const Color primary = Color(0xFF00C9DE); // focus and active controls
  static const Color secondary = Color(0xFFABABAB); // supporting accents
  static const Color danger = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);

  // ---- Text ----
  static const Color textHigh = Color(0xFFFDFDFD);
  static const Color textMed = Color(0xFFABABAB); // 70%
  static const Color textLow = Color(0xFF9B9B9B); // 50%

  // ---- Timeline clip colors per type ----
  static const Color clipVideo = Color(0xFF3B3B3B);
  static const Color clipAudio = Color(0xFF00AFC0);
  static const Color clipText = Color(0xFFE47100);
  static const Color clipCaption = Color(0xFFFDD671);
  static const Color clipOverlay = Color(0xFF626262);

  // Sampled from the light media-library and project screens.
  static const Color libraryBackground = Color(0xFFFDFDFD);
  static const Color libraryPanel = Color(0xFFF0F3F5);
  static const Color libraryCard = Color(0xFFFFFFFF);
  static const Color libraryBorder = Color(0xFFD6D6D6);
  static const Color libraryInk = Color(0xFF121212);
  static const Color librarySecondaryInk = Color(0xFF525252);

  static ThemeData get libraryTheme {
    final scheme = const ColorScheme.light(
      primary: libraryInk,
      onPrimary: libraryCard,
      primaryContainer: libraryPanel,
      onPrimaryContainer: libraryInk,
      secondary: libraryInk,
      secondaryContainer: libraryPanel,
      surface: libraryBackground,
      onSurface: libraryInk,
      onSurfaceVariant: librarySecondaryInk,
      outline: libraryBorder,
      error: danger,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: libraryBackground,
      cardTheme: const CardThemeData(color: libraryCard, elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(radiusM)),
          side: BorderSide(color: libraryBorder))),
      appBarTheme: const AppBarTheme(
        backgroundColor: libraryBackground,
        foregroundColor: libraryInk,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        elevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(backgroundColor: action,
          foregroundColor: libraryInk),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true, fillColor: libraryPanel,
        border: OutlineInputBorder(borderSide: BorderSide(color: libraryBorder)),
        enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: libraryBorder)),
      ),
    );
  }

  // ---- Spacing & radius ----
  static const double radiusS = 8;
  static const double radiusM = 12;
  static const double radiusL = 16;
  static const double gap = 12;

  // ---- Gradient used for logo / primary hero elements ----
  static const LinearGradient brandGradient = LinearGradient(
    colors: [action, action],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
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
      materialTapTargetSize: MaterialTapTargetSize.padded,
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
          backgroundColor: action,
          foregroundColor: bg,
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
        overlayColor: Color(0x2700C9DE),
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

class BrandButton extends StatelessWidget {
  const BrandButton({
    super.key, required this.onPressed, required this.child, this.icon,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final VoidCallback? onPressed;
  final Widget child;
  final IconData? icon;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: enabled ? CP.action : CP.surfaceHigh,
        borderRadius: BorderRadius.circular(CP.radiusM),
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          foregroundColor: CP.bg,
          disabledForegroundColor: CP.textLow,
          padding: padding,
          minimumSize: const Size(0, 48),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: icon == null ? child : Row(
          mainAxisSize: MainAxisSize.min,
          children: [Icon(icon, size: 19), const SizedBox(width: 8), Flexible(child: child)],
        ),
      ),
    );
  }
}
