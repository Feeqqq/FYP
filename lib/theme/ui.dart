import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// JomBola "Matchday" design tokens — flat, functional, one signal accent.
///
/// Source of truth: `~/share/jombola_ui_v3.html`.
/// Rules: flat surfaces (no gradients/shadows/glows), hairline dividers,
/// Inter Tight for headings + numerals, Inter for body/controls, sentence-case
/// headings, accent reserved for primary actions and "live".
class Ui {
  Ui._();

  // ---- colour (flat, no gradients) ---------------------------------------
  static const Color canvas = Color(0xFF0E0F11);
  static const Color surface = Color(0xFF17181C);
  static const Color surface2 = Color(0xFF1E2025);

  static const Color ink = Color(0xFFF1F2F3);
  static const Color muted = Color(0xFF8C9099);
  static const Color dim = Color(0xFF6B6F78);

  /// Single signal accent — primary actions, live states. (Name kept as
  /// `volt` so older call-sites keep compiling; it is the orange signal now.)
  static const Color volt = Color(0xFFFF4D1F);
  static const Color voltDark = Color(0xFFE03E13); // pressed
  static const Color voltDim = Color(0x26FF4D1F); // 15% signal tint
  static const Color onVolt = Color(0xFFFFFFFF); // text/icon on accent

  static const Color heat = Color(0xFFFF4D1F);
  static const Color heatDim = Color(0x24FF4D1F);
  static const Color heatTint = Color(0xFFFF8A66);

  static const Color squadBlue = Color(0xFF6AA6FF);
  static const Color squadBlueTint = Color(0xFF8FB9FF);
  static const Color squadBlueDim = Color(0x246AA6FF);
  static const Color squadOrange = Color(0xFFFF4D1F);
  static const Color squadOrangeTint = Color(0xFFFF8A66);

  static const Color green = Color(0xFF2FBF71);
  static const Color greenDim = Color(0x242FBF71);
  static const Color red = Color(0xFFFF5D5D);
  static const Color redDim = Color(0x1FFF5D5D);

  /// 1px hairline borders on flat surfaces.
  static const Color hairline = Color(0xFF2A2C33);
  static const Color hairlineStrong = Color(0xFF3A3D46);

  // ---- shape --------------------------------------------------------------
  static const double rCard = 14;
  static const double rInner = 10;
  static const double rCtl = 10;
  static const double rPill = 999;

  // ---- spacing (4-pt grid) -----------------------------------------------
  static const double pagePad = 16;

  // ---- type ---------------------------------------------------------------
  /// Inter Tight 700 — headings, dates, prices, scores. Sentence case,
  /// negative tracking, never italic, never force-uppercased.
  static TextStyle display({
    double size = 24,
    Color color = ink,
    double height = 1.15,
    FontWeight weight = FontWeight.w700,
    double letterSpacing = -0.02,
  }) {
    return GoogleFonts.interTight(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing * size,
      color: color,
    );
  }

  /// Inter — body copy, labels, buttons.
  static TextStyle body({
    double size = 13,
    Color color = ink,
    FontWeight weight = FontWeight.w400,
    double height = 1.42,
    double letterSpacing = 0.0,
  }) {
    return GoogleFonts.inter(
      fontSize: size,
      color: color,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  /// 11px, w600, +0.08em tracking, muted — small section labels only.
  static TextStyle eyebrow({Color color = muted}) {
    return GoogleFonts.inter(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.9,
      color: color,
      height: 1.2,
    );
  }

  /// Tabular display numerals (prices, scores, counters).
  static TextStyle number({double size = 20, Color color = ink, double height = 1.1}) {
    return GoogleFonts.interTight(
      fontSize: size,
      fontWeight: FontWeight.w700,
      height: height,
      letterSpacing: -0.02 * size,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// App-wide ThemeData (Material 3 dark, flat).
  static ThemeData theme() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: canvas,
      colorScheme: const ColorScheme.dark(
        primary: volt,
        onPrimary: onVolt,
        secondary: volt,
        onSecondary: onVolt,
        surface: surface,
        onSurface: ink,
        error: red,
      ),
      splashFactory: InkRipple.splashFactory,
      highlightColor: Colors.transparent,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surface2,
        elevation: 0,
        contentTextStyle: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: ink,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rCtl),
          side: const BorderSide(color: hairline),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rCard),
          side: const BorderSide(color: hairline),
        ),
        titleTextStyle: display(size: 18),
        contentTextStyle: body(size: 13, color: muted),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(rCard)),
          side: BorderSide(color: hairline),
        ),
        showDragHandle: true,
      ),
      dividerTheme: const DividerThemeData(color: hairline, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface2,
        hintStyle: body(size: 14, color: dim),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rCtl),
          borderSide: const BorderSide(color: hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rCtl),
          borderSide: const BorderSide(color: hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rCtl),
          borderSide: const BorderSide(color: hairlineStrong, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rCtl),
          borderSide: const BorderSide(color: red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rCtl),
          borderSide: const BorderSide(color: red, width: 1.4),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: ink,
        linearTrackColor: Color(0xFF1E2025),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? volt : surface2,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(hairlineStrong),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: volt,
          foregroundColor: onVolt,
          elevation: 0,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rCtl)),
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: const BorderSide(color: hairlineStrong),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rCtl)),
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ink,
          textStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: ink,
        textColor: ink,
        tileColor: Colors.transparent,
      ),
    );
  }
}
