import 'package:flutter/material.dart';

import '../../domain/entities/verdict.dart';

/// Tokens from DESIGN.md §6. Dark follows the system setting (§6.1).
abstract final class AppTheme {
  static const primary = Color(0xFF0B5D57);

  static ThemeData light() => _build(
    ColorScheme.fromSeed(seedColor: primary).copyWith(
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFCDEDE8),
      onPrimaryContainer: const Color(0xFF00201D),
      surface: Colors.white,
      onSurface: const Color(0xFF1A1C1B),
      onSurfaceVariant: const Color(0xFF454B49),
      outline: const Color(0xFF8A928F),
      outlineVariant: const Color(0xFFD3D9D6),
    ),
    background: const Color(0xFFF7F8F7),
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
    const text = TextTheme(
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
        fontWeight: FontWeight.w600,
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
      bodySmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
      ),
    );
    final shape12 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    return ThemeData(
      colorScheme: scheme,
      fontFamily: 'PlusJakartaSans', // bundled (DESIGN §6.2), works offline
      scaffoldBackgroundColor: background,
      textTheme: text,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(backgroundColor: background),
      extensions: [risk],
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.brightness == Brightness.light
            ? Colors.white
            : scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          shape: shape12,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: shape12,
          textStyle: text.labelLarge,
        ),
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
