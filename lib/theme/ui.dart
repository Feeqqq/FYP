import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// JomBola "Hermes Amber" design tokens — the Hermes dashboard skin applied to
/// JomBola: amber #FFAC02 on near-black #170D02, Oswald display + Mona Sans
/// body, amber hairline borders, squared 4px controls, dot-grid backdrop.
///
/// Source of truth: `~/share/jombola_ui_v6.html`.
/// Flat surfaces only (no gradients on cards, no shadows, no glow on controls,
/// no watermark numerals).
class Ui {
  Ui._();

  // ---- colour (Hermes amber on near-black) --------------------------------
  static const Color canvas = Color(0xFF170D02);
  static const Color surface = Color(0xFF1E1304);
  static const Color surface2 = Color(0xFF271A06);

  static const Color ink = Color(0xFFFFFFFF);
  static const Color muted = Color(0xFFB3A288);
  static const Color dim = Color(0xFF86765D);

  /// Amber — the single accent: primary CTA, prices, LIVE, selected.
  static const Color volt = Color(0xFFFFAC02);
  static const Color voltDark = Color(0xFFD48F00); // pressed
  static const Color voltDim = Color(0x1FFFAC02); // 12% amber
  static const Color onVolt = Color(0xFF170D02); // ink on amber

  /// Selected segment = amber block with dark ink.
  static const Color inverse = Color(0xFFFFAC02);
  static const Color onInverse = Color(0xFF170D02);

  /// Pending / unpaid / squad orange (coral, distinct from the amber accent).
  static const Color heat = Color(0xFFFF6B3D);
  static const Color heatDim = Color(0x24FF6B3D);
  static const Color heatTint = Color(0xFFFF9A78);

  static const Color squadBlue = Color(0xFF7FA8FF);
  static const Color squadBlueTint = Color(0xFFB3CCFF);
  static const Color squadBlueDim = Color(0x247FA8FF);
  static const Color squadOrange = Color(0xFFFF6B3D);
  static const Color squadOrangeTint = Color(0xFFFF9A78);

  static const Color green = Color(0xFF5ED08A);
  static const Color greenDim = Color(0x245ED08A);
  static const Color red = Color(0xFFFF6B6B);
  static const Color redDim = Color(0x1FFF6B6B);

  /// Hairlines are amber at 18% / 35% (as on the Hermes sign-in page).
  static const Color hairline = Color(0x2EFFAC02);
  static const Color hairlineStrong = Color(0x59FFAC02);
  static const Color track = Color(0x1AFFAC02);

  // ---- shape (restrained) -------------------------------------------------
  static const double rCard = 8;
  static const double rInner = 6;
  static const double rCtl = 4;
  static const double rTag = 4;
  static const double rPill = 999;

  // ---- spacing (4-pt grid) -----------------------------------------------
  static const double pagePad = 16;

  // ---- type ---------------------------------------------------------------
  /// Oswald 600 — uppercase headlines, dates, prices, scores.
  static TextStyle display({
    double size = 24,
    Color color = ink,
    double height = 1.05,
    FontWeight weight = FontWeight.w600,
    double letterSpacing = 0.02,
  }) {
    return GoogleFonts.oswald(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing * size,
      color: color,
    );
  }

  /// Mona Sans — body copy, labels, inputs, facts.
  static TextStyle body({
    double size = 13,
    Color color = ink,
    FontWeight weight = FontWeight.w400,
    double height = 1.45,
    double letterSpacing = 0.0,
  }) {
    return GoogleFonts.monaSans(
      fontSize: size,
      color: color,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  /// Mona Sans 10.5 / w600 / +0.14em — small uppercase section labels.
  static TextStyle eyebrow({Color color = muted}) {
    return GoogleFonts.monaSans(
      fontSize: 10.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.4,
      color: color,
      height: 1.2,
    );
  }

  /// Oswald tabular numerals (prices, scores, dates).
  static TextStyle number({double size = 20, Color color = ink, double height = 1.0}) {
    return GoogleFonts.oswald(
      fontSize: size,
      fontWeight: FontWeight.w600,
      height: height,
      letterSpacing: 0.01 * size,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// App-wide ThemeData (Material 3 dark, Hermes amber, squared controls).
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
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surface2,
        elevation: 0,
        contentTextStyle: GoogleFonts.monaSans(fontSize: 13, fontWeight: FontWeight.w500, color: ink),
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
        titleTextStyle: display(size: 22),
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
          borderSide: const BorderSide(color: volt, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rCtl),
          borderSide: const BorderSide(color: red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rCtl),
          borderSide: const BorderSide(color: red, width: 1.2),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: volt, linearTrackColor: track),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? onVolt : muted,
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
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rCtl)),
          textStyle: GoogleFonts.oswald(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.4,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: const BorderSide(color: hairlineStrong),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rCtl)),
          textStyle: GoogleFonts.oswald(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.4,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: volt,
          textStyle: GoogleFonts.monaSans(fontSize: 13, fontWeight: FontWeight.w600),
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
