import 'package:flutter/material.dart';

import '../../domain/entities/verdict.dart';

/// Tokens from DESIGN.md §6 (Super-app redesign, Dec 2026). Dark follows the
/// system setting (§6.1).
abstract final class AppTheme {
  /// Brand green. Darker than the mockup's #00A86B so white text on buttons
  /// keeps 4.5:1 (#00A86B gives 3.1:1).
  static const primary = Color(0xFF00874F);

  /// Home header gradient. White text keeps 4.5:1 on both stops (4.6 / 5.4).
  static const headerGradient = [Color(0xFF00874F), Color(0xFF007A4C)];

  static ThemeData light() => _build(
    ColorScheme.fromSeed(seedColor: primary).copyWith(
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFD6F5E7),
      onPrimaryContainer: const Color(0xFF00492D),
      secondaryContainer: const Color(0xFFD6F5E7),
      onSecondaryContainer: const Color(0xFF00492D),
      surface: Colors.white,
      surfaceContainerLow: const Color(0xFFF2F5F3),
      surfaceContainer: const Color(0xFFF2F5F3),
      surfaceContainerHighest: const Color(0xFFE8ECEA),
      onSurface: const Color(0xFF111814),
      onSurfaceVariant: const Color(0xFF4A554F),
      outline: const Color(0xFF7C8A83),
      outlineVariant: const Color(
        0xFFD5DCD8,
      ), // dividers and card edges, visible on white
    ),
    background: Colors.white,
    risk: RiskColors.light,
  );

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
    );
    return _build(scheme, background: scheme.surface, risk: RiskColors.dark);
  }

  static ThemeData _build(
    ColorScheme scheme, {
    required Color background,
    required RiskColors risk,
  }) {
    // Font set on the styles themselves: component themes (buttons, app bar)
    // copy these and would otherwise fall back to Roboto.
    final text = const TextTheme(
      displaySmall: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.2,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      titleLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
      titleMedium: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.4,
      ),
      bodyLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w400,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.5,
      ),
      labelLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.25,
      ),
      // 15, not 14: subtitles and notes are read by older users too.
      bodySmall: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.4,
      ),
    ).apply(fontFamily: 'Onest');
    // Radius 28 = a full pill at one line, a rounded box when large text
    // wraps the label (a StadiumBorder would clip the second line).
    final pill = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(28),
    );
    final light = scheme.brightness == Brightness.light;
    return ThemeData(
      colorScheme: scheme,
      fontFamily: 'Onest', // bundled (DESIGN §6.2), works offline
      scaffoldBackgroundColor: background,
      textTheme: text,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge!.copyWith(
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      extensions: [risk],
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: light ? Colors.white : scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          shape: pill,
          textStyle: text.labelLarge!.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: pill,
          side: BorderSide(color: scheme.outline),
          textStyle: text.labelLarge!.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outline),
      ),
      // Outlined like the mockup: a 3:1 edge (outline) tells elderly users
      // where to tap, on a plain surface.
      inputDecorationTheme: InputDecorationTheme(
        helperMaxLines: 3,
        errorMaxLines: 3,
        helperStyle: text.bodySmall!.copyWith(
          color: scheme.onSurfaceVariant,
          height: 1.6, // a little air between the field and its hint
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outline, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outline, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: risk.danger.accent, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: risk.danger.accent, width: 2),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        minVerticalPadding: 12,
        // Same height with or without a subtitle, so menu rows line up.
        minTileHeight: 68,
        titleTextStyle: text.bodyLarge!.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        subtitleTextStyle: text.bodySmall!.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        iconColor: scheme.onSurfaceVariant,
      ),
      // Expansion tiles live inside cards; no extra lines when opened.
      expansionTileTheme: const ExpansionTileThemeData(
        shape: Border(),
        collapsedShape: Border(),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: pill,
          side: BorderSide(color: scheme.outline),
          selectedBackgroundColor: scheme.primaryContainer,
          selectedForegroundColor: scheme.onPrimaryContainer,
          minimumSize: const Size(0, 48),
          // Tighter than the default 12+12 so four labels fit one line on a
          // 360 dp phone ("Waspada" broke as "Waspad/a").
          padding: const EdgeInsets.symmetric(horizontal: 4),
          textStyle: text.labelLarge!.copyWith(fontSize: 15),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: light ? Colors.white : scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}

/// Risk colours (DESIGN §6.1). Not Material `error`, so meaning stays fixed.
class RiskPalette {
  const RiskPalette(this.accent, this.container, this.onContainer, this.icon);

  final Color accent;
  final Color container;
  final Color onContainer;
  final IconData icon;
}

/// The four risk palettes for the current brightness: `context.risk.danger`.
class RiskColors extends ThemeExtension<RiskColors> {
  const RiskColors(this.danger, this.caution, this.safe, this.unknown);

  final RiskPalette danger;
  final RiskPalette caution;
  final RiskPalette safe;
  final RiskPalette unknown;

  RiskPalette of(RiskLevel level) => switch (level) {
    RiskLevel.danger => danger,
    RiskLevel.caution => caution,
    RiskLevel.safe => safe,
  };

  static const light = RiskColors(
    RiskPalette(
      Color(0xFFB3261E),
      Color(0xFFFCE8E6),
      Color(0xFF5C1410),
      Icons.dangerous_rounded,
    ),
    RiskPalette(
      Color(0xFF8F5300),
      Color(0xFFFFF1DC),
      Color(0xFF4A2B00),
      Icons.warning_rounded,
    ),
    RiskPalette(
      Color(0xFF1E6B34),
      Color(0xFFE3F3E7),
      Color(0xFF0E3A1B),
      Icons.check_circle_rounded,
    ),
    RiskPalette(
      Color(0xFF5B6360),
      Color(0xFFECEFEE),
      Color(0xFF2B302E),
      Icons.help_rounded,
    ),
  );

  /// DESIGN §6.1: dark containers, light text; accents lightened for dark surfaces.
  static const dark = RiskColors(
    RiskPalette(
      Color(0xFFFFB4AB),
      Color(0xFF5C1410),
      Color(0xFFFFDAD6),
      Icons.dangerous_rounded,
    ),
    RiskPalette(
      Color(0xFFFFB95C),
      Color(0xFF4A2B00),
      Color(0xFFFFDDB3),
      Icons.warning_rounded,
    ),
    RiskPalette(
      Color(0xFF7FD99A),
      Color(0xFF0E3A1B),
      Color(0xFFC8F0D2),
      Icons.check_circle_rounded,
    ),
    RiskPalette(
      Color(0xFFBFC9C5),
      Color(0xFF2B302E),
      Color(0xFFDDE4E1),
      Icons.help_rounded,
    ),
  );

  @override
  RiskColors copyWith() => this;

  @override
  RiskColors lerp(RiskColors? other, double t) =>
      other == null || t < .5 ? this : other;
}

extension RiskColorsOf on BuildContext {
  RiskColors get risk => Theme.of(this).extension<RiskColors>()!;
}
