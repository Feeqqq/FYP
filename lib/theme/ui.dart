import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// JomBola "Volt" design tokens — the direction from the concept board the
/// user approved (`~/share/jombola_ui_v2.html`): dark gunmetal canvas, one
/// electric volt accent, Barlow Condensed Italic 800 display, Inter body,
/// big-radius cards (28) and pill buttons.
class Ui {
  Ui._();

  // ---- colour -------------------------------------------------------------
  static const Color canvas = Color(0xFF07080A);
  static const Color surface = Color(0xFF101216);
  static const Color surface2 = Color(0xFF161A20);
  static const Color cardTop = Color(0xFF14171D);
  static const Color cardBottom = Color(0xFF0F1115);

  static const Color ink = Color(0xFFF4F6F4);
  static const Color muted = Color(0xFF8F97A3);
  static const Color dim = Color(0xFF6F7681);

  /// Electric volt — primary accent (CTAs, prices, active, positive states).
  static const Color volt = Color(0xFFD9FF3F);
  static const Color voltDark = Color(0xFFB5E62E);
  static const Color voltDim = Color(0x24D9FF3F); // 14%
  static const Color onVolt = Color(0xFF0A0B0D);

  static const Color inverse = Color(0xFFD9FF3F);
  static const Color onInverse = Color(0xFF0A0B0D);

  /// Heat — live / pending / warnings.
  static const Color heat = Color(0xFFFF5A1F);
  static const Color heatDim = Color(0x24FF5A1F);
  static const Color heatTint = Color(0xFFFFB18F);

  /// Squads.
  static const Color squadBlue = Color(0xFF4B8BFF);
  static const Color squadBlueTint = Color(0xFF9CC0FF);
  static const Color squadBlueDim = Color(0x1F4B8BFF);
  static const Color squadOrange = Color(0xFFFF5A1F);
  static const Color squadOrangeTint = Color(0xFFFFB18F);
  static const Color squadOrangeDim = Color(0x24FF5A1F);

  static const Color green = Color(0xFF39B54A);
  static const Color greenDim = Color(0x2439B54A);
  static const Color red = Color(0xFFFF4A4A);
  static const Color redDim = Color(0x1FFF4A4A);

  /// 1px hairlines on dark surfaces (white 8% / 14%).
  static const Color hairline = Color(0x14FFFFFF);
  static const Color hairlineStrong = Color(0x24FFFFFF);
  static const Color track = Color(0x14FFFFFF);

  // ---- shape --------------------------------------------------------------
  static const double rCard = 28;
  static const double rInner = 18;
  static const double rCtl = 18;
  static const double rTag = 999;
  static const double rPill = 999;

  // ---- spacing ------------------------------------------------------------
  static const double pagePad = 20;

  // ---- type ---------------------------------------------------------------
  /// Barlow Condensed Italic 800 — the Volt display voice: headlines, dates,
  /// prices, scores. Uppercase applied by the widgets.
  static TextStyle display({
    double size = 38,
    Color color = ink,
    double height = 0.88,
    FontWeight weight = FontWeight.w800,
    double letterSpacing = 0.01,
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

  /// Inter — body, labels, inputs, facts.
  static TextStyle body({
    double size = 13,
    Color color = ink,
    FontWeight weight = FontWeight.w500,
    double height = 1.5,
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

  /// Inter 10 / w800 / wide tracking — the small volt eyebrows.
  static TextStyle eyebrow({Color color = volt}) {
    return GoogleFonts.inter(
      fontSize: 10,
      fontWeight: FontWeight.w800,
      letterSpacing: 2.2,
      color: color,
      height: 1.1,
    );
  }

  /// Tabular condensed italic numerals (prices, scores, counters).
  static TextStyle number({double size = 34, Color color = ink, double height = 0.86}) {
    return GoogleFonts.barlowCondensed(
      fontSize: size,
      fontStyle: FontStyle.italic,
      fontWeight: FontWeight.w800,
      height: height,
      letterSpacing: 0.005 * size,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// App-wide ThemeData (Material 3 dark, Volt).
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
        contentTextStyle: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w700, color: ink, letterSpacing: 0.4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rInner),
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
        titleTextStyle: display(size: 30),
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
        fillColor: surface,
        hintStyle: body(size: 12.5, color: muted, weight: FontWeight.w600),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rInner),
          borderSide: const BorderSide(color: red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rInner),
          borderSide: const BorderSide(color: red, width: 1.4),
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
          minimumSize: const Size.fromHeight(56),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.barlowCondensed(
            fontSize: 19,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: const BorderSide(color: hairlineStrong),
          minimumSize: const Size.fromHeight(56),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.barlowCondensed(
            fontSize: 19,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: volt,
          textStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
      listTileTheme: const ListTileThemeData(iconColor: ink, textColor: ink, tileColor: Colors.transparent),
    );
  }
}
