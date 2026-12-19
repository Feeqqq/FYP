import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// JomBola "Matchday / Edge" design tokens — flat and functional, with a
/// sport-editorial edge: condensed uppercase display, solid status blocks,
/// sharp controls, one signal accent.
///
/// Source of truth: `~/share/jombola_ui_v4.html`.
/// Flat surfaces only (no gradients / shadows / glows / blur / watermarks).
/// Barlow Condensed 800 for headings, dates, prices, scores.
/// Inter for body, labels, inputs. Signal orange ONLY for primary actions + LIVE.
class Ui {
  Ui._();

  // ---- colour (flat) ------------------------------------------------------
  static const Color canvas = Color(0xFF09090A);
  static const Color surface = Color(0xFF141416);
  static const Color surface2 = Color(0xFF1C1D20);

  static const Color ink = Color(0xFFFFFFFF);
  static const Color muted = Color(0xFF9A9DA5);
  static const Color dim = Color(0xFF6E7178);

  /// Signal accent — primary actions and LIVE only. (Name kept as `volt` so
  /// call-sites keep compiling.)
  static const Color volt = Color(0xFFFF4D1F);
  static const Color voltDark = Color(0xFFD93C12); // pressed
  static const Color voltDim = Color(0x26FF4D1F);
  static const Color onVolt = Color(0xFFFFFFFF);

  /// White block / black ink — selected segments, chips.
  static const Color inverse = Color(0xFFFFFFFF);
  static const Color onInverse = Color(0xFF0B0B0C);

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

  /// 1px rules on flat surfaces (scoreboard rules use 2px ink directly).
  static const Color hairline = Color(0xFF2A2B30);
  static const Color hairlineStrong = Color(0xFF3F4046);
  static const Color track = Color(0xFF24252A);

  // ---- shape --------------------------------------------------------------
  static const double rCard = 12;
  static const double rInner = 8;
  static const double rCtl = 8;
  static const double rTag = 4;
  static const double rPill = 999;

  // ---- spacing (4-pt grid) -----------------------------------------------
  static const double pagePad = 16;

  // ---- type ---------------------------------------------------------------
  /// Barlow Condensed 800 — headings, dates, prices, scores. Uppercase is
  /// applied by the widgets; never italic.
  static TextStyle display({
    double size = 24,
    Color color = ink,
    double height = 0.95,
    FontWeight weight = FontWeight.w800,
    double letterSpacing = 0.02,
  }) {
    return GoogleFonts.barlowCondensed(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing * size,
      color: color,
    );
  }

  /// Inter — body copy, labels, inputs, facts.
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

  /// Inter 10.5 / w700 / +0.14em — small uppercase section labels.
  static TextStyle eyebrow({Color color = muted}) {
    return GoogleFonts.inter(
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.5,
      color: color,
      height: 1.2,
    );
  }

  /// Tabular condensed numerals (prices, scores, dates).
  static TextStyle number({double size = 20, Color color = ink, double height = 0.95}) {
    return GoogleFonts.barlowCondensed(
      fontSize: size,
      fontWeight: FontWeight.w800,
      height: height,
      letterSpacing: 0.01 * size,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// App-wide ThemeData (Material 3 dark, flat, sharp).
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
        contentTextStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: ink),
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
        titleTextStyle: display(size: 21),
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
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: ink, linearTrackColor: track),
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
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rCtl)),
          textStyle: GoogleFonts.barlowCondensed(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: const BorderSide(color: ink, width: 1.5),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rCtl)),
          textStyle: GoogleFonts.barlowCondensed(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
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
