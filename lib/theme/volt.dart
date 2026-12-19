import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// JomBola "VOLT" design tokens.
///
/// Every screen should pull colours, radii and text styles from here (or from
/// `lib/widgets/volt.dart`) instead of hardcoding `Color(0x…)` / `TextStyle`.
/// Source of truth: `~/share/jombola_ui_v2.html` concept board.
class Volt {
  Volt._();

  // ---- colour -------------------------------------------------------------
  static const Color canvas = Color(0xFF07080A);
  static const Color surface = Color(0xFF101216);
  static const Color surface2 = Color(0xFF161A20);
  static const Color cardTop = Color(0xFF14171D);
  static const Color cardBottom = Color(0xFF0F1115);

  static const Color ink = Color(0xFFF4F6F4);
  static const Color muted = Color(0xFF8F97A3);

  /// Primary accent — CTAs, prices, active states, checks.
  static const Color volt = Color(0xFFD9FF3F);
  static const Color voltDark = Color(0xFFB5E62E); // gradient end
  static const Color voltDim = Color(0x24D9FF3F); // 14% volt tint

  /// LIVE badge / pending / warning.
  static const Color heat = Color(0xFFFF5A1F);
  static const Color heatDim = Color(0x21FF5A1F);
  static const Color heatTint = Color(0xFFFFB18F);

  /// Squad colours.
  static const Color squadBlue = Color(0xFF4B8BFF);
  static const Color squadBlueTint = Color(0xFF9CC0FF);
  static const Color squadBlueDim = Color(0x1F4B8BFF);
  static const Color squadOrange = Color(0xFFFF5A1F);
  static const Color squadOrangeTint = Color(0xFFFFB18F);

  static const Color red = Color(0xFFFF4A4A);
  static const Color green = Color(0xFF39B54A); // success snackbars

  /// 1px hairlines on dark surfaces.
  static const Color hairline = Color(0x14FFFFFF); // white 8%
  static const Color hairlineStrong = Color(0x24FFFFFF); // white 14%

  /// Dark ink used on top of volt fills.
  static const Color onVolt = Color(0xFF0A0B0D);

  // ---- shape --------------------------------------------------------------
  static const double rCard = 28;
  static const double rInner = 18;
  static const double rPill = 999;

  // ---- spacing ------------------------------------------------------------
  static const double pagePad = 20;

  // ---- type ---------------------------------------------------------------
  /// Condensed italic display style — headlines, dates, prices, scores,
  /// section titles. Always uppercase in the widget.
  static TextStyle display({
    double size = 38,
    Color color = ink,
    double height = 0.9,
    FontWeight weight = FontWeight.w800,
    double letterSpacing = 0.005,
  }) {
    return GoogleFonts.barlowCondensed(
      fontSize: size,
      fontStyle: FontStyle.italic,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing * size,
      color: color,
    );
  }

  /// Inter — body copy, labels, inputs.
  static TextStyle body({
    double size = 13,
    Color color = ink,
    FontWeight weight = FontWeight.w500,
    double height = 1.45,
    double letterSpacing = 0.1,
  }) {
    return GoogleFonts.inter(
      fontSize: size,
      color: color,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  /// Small uppercase eyebrow label (10px, wide tracking, volt).
  static TextStyle eyebrow({Color color = volt}) {
    return GoogleFonts.inter(
      fontSize: 10,
      fontWeight: FontWeight.w800,
      letterSpacing: 2.4,
      color: color,
      height: 1.1,
    );
  }

  /// Tabular numeric display (scores, prices).
  static TextStyle number({double size = 34, Color color = ink, double height = 0.86}) {
    return GoogleFonts.barlowCondensed(
      fontSize: size,
      fontStyle: FontStyle.italic,
      fontWeight: FontWeight.w800,
      height: height,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// App-wide ThemeData (Material 3 dark).
  static ThemeData theme() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: canvas,
      colorScheme: const ColorScheme.dark(
        primary: volt,
        onPrimary: onVolt,
        secondary: heat,
        onSecondary: onVolt,
        surface: surface,
        onSurface: ink,
        error: red,
      ),
      splashFactory: InkSparkle.splashFactory,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surface2,
        contentTextStyle: GoogleFonts.inter(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: ink,
          letterSpacing: 0.4,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rCard)),
        titleTextStyle: display(size: 26),
        contentTextStyle: body(size: 13, color: muted),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(rCard)),
        ),
        showDragHandle: true,
      ),
      dividerTheme: const DividerThemeData(color: hairline, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: body(size: 12.5, color: muted, weight: FontWeight.w600),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rInner),
          borderSide: const BorderSide(color: hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rInner),
          borderSide: const BorderSide(color: hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rInner),
          borderSide: const BorderSide(color: volt, width: 1.4),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: volt,
        linearTrackColor: Color(0x14FFFFFF),
      ),
    );
  }
}
