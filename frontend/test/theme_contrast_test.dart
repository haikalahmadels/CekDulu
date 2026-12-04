import 'dart:math';

import 'package:cekdulu/app/theme/app_theme.dart';
import 'package:cekdulu/core/ui/risk_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG 2.1 contrast ratio.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + .05) / (min(la, lb) + .05);
}

/// NFR-A2 / DESIGN A1: risk colours keep 4.5:1 in both themes.
void main() {
  for (final theme in [AppTheme.light(), AppTheme.dark()]) {
    final risk = theme.extension<RiskColors>()!;
    final card = theme.cardTheme.color!;
    final name = theme.brightness.name;
    for (final (level, p) in [
      ('danger', risk.danger),
      ('caution', risk.caution),
      ('safe', risk.safe),
      ('unknown', risk.unknown),
    ]) {
      test('$name $level', () {
        expect(contrast(p.onContainer, p.container), greaterThanOrEqualTo(4.5));
        // Accents colour text and outlines on the page and on cards.
        expect(
          contrast(p.accent, theme.scaffoldBackgroundColor),
          greaterThanOrEqualTo(4.5),
        );
        expect(contrast(p.accent, card), greaterThanOrEqualTo(4.5));
      });
    }
    test('$name danger button text', () {
      expect(
        contrast(risk.danger.container, risk.danger.accent),
        greaterThanOrEqualTo(4.5),
      );
    });
  }

  // Result card (Bank Digital style): its text colour on both gradient stops.
  for (final MapEntry(key: level, value: (from, to, fg))
      in heroColors.entries) {
    test('result card ${level.name}', () {
      expect(contrast(fg, from), greaterThanOrEqualTo(4.5));
      expect(contrast(fg, to), greaterThanOrEqualTo(4.5));
    });
  }
  test('home header and primary buttons keep white text readable', () {
    for (final c in [...AppTheme.headerGradient, AppTheme.primary]) {
      expect(contrast(Colors.white, c), greaterThanOrEqualTo(4.5));
    }
  });
}
