import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// JomBola "Volt (clean)" design tokens — the neon Volt identity without the
/// slop: flat gunmetal surfaces, electric lime accent, Barlow Condensed Italic
/// display, round cards and pill controls. NO gradients, glows, blur, textures
/// or watermark numerals.
///
/// Source of truth: `~/share/jombola_ui_v5.html`.
class Ui {
  Ui._();

  // ---- colour (flat) ------------------------------------------------------
  static const Color canvas = Color(0xFF0B0C0E);
  static const Color surface = Color(0xFF15171B);
  static const Color surface2 = Color(0xFF1C1F24);

  static const Color ink = Color(0xFFF2F4F4);
  static const Color muted = Color(0xFF8F97A3);
  static const Color dim = Color(0xFF6B727C);

  /// Electric lime — the one accent: primary CTAs, prices, LIVE, selected.
  static const Color volt = Color(0xFFD9FF3F);
  static const Color voltDark = Color(0xFFC2E82F); // pressed
  static const Color voltDim = Color(0x1FD9FF3F); // 12% lime tint
  static const Color onVolt = Color(0xFF0A0B0D); // ink on lime

  /// Selected controls (chips/segments) = lime fill with dark ink.
  static const Color inverse = Color(0xFFD9FF3F);
  static const Color onInverse = Color(0xFF0A0B0D);

  static const Color heat = Color(0xFFFF7A45);
  static const Color heatDim = Color(0x24FF7A45);
  static const Color heatTint = Color(0xFFFFA184);

  static const Color squadBlue = Color(0xFF5B9DFF);
  static const Color squadBlueTint = Color(0xFF9CC0FF);
  static const Color squadBlueDim = Color(0x295B9DFF);
  static const Color squadOrange = Color(0xFFFF7A45);
  static const Color squadOrangeTint = Color(0xFFFFA184);

  static const Color green = Color(0xFF2FBF71);
  static const Color greenDim = Color(0x242FBF71);
  static const Color red = Color(0xFFFF5D5D);
  static const Color redDim = Color(0x1FFF5D5D);

  /// 1px hairlines on flat surfaces.
  static const Color hairline = Color(0xFF262A31);
  static const Color hairlineStrong = Color(0xFF363B44);
  static const Color track = Color(0xFF24272D);

  // ---- shape --------------------------------------------------------------
  static const double rCard = 20;
  static const double rInner = 14;
  static const double rCtl = 14;
  static const double rTag = 999;
  static const double rPill = 999;

  // ---- spacing (4-pt grid) -----------------------------------------------
  static const double pagePad = 16;

  // ---- type ---------------------------------------------------------------
  /// Barlow Condensed **Italic** 800 — headlines, dates, prices, scores.
  static TextStyle display({
    double size = 24,
    Color color = ink,
    double height = 0.92,
    FontWeight weight = FontWeight.w800,
    double letterSpacing = 0.02,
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

  /// Inter 11 / w600 / +0.9 tracking — small uppercase section labels.
  static TextStyle eyebrow({Color color = muted}) {
    return GoogleFonts.inter(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.9,
      color: color,
      height: 1.2,
    );
  }

  /// Condensed ITALIC tabular numerals (prices, scores, dates).
  static TextStyle number({double size = 20, Color color = ink, double height = 0.85}) {
    return GoogleFonts.barlowCondensed(
      fontSize: size,
      fontStyle: FontStyle.italic,
      fontWeight: FontWeight.w800,
      height: height,
      letterSpacing: 0.01 * size,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// App-wide ThemeData (Material 3 dark, flat, pill controls).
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
        titleTextStyle: display(size: 24),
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
          minimumSize: const Size.fromHeight(54),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.barlowCondensed(
            fontSize: 19,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: const BorderSide(color: hairlineStrong),
          minimumSize: const Size.fromHeight(54),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.barlowCondensed(
            fontSize: 19,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: volt,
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
