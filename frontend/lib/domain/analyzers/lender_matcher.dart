import '../entities/rules_pack.dart';
import '../entities/verdict.dart';

/// Is a lender name on the OJK licensed list? (PRD F-07). Fuzzy, pure Dart.
class LenderMatcher {
  const LenderMatcher(this.pack);

  final RulesPack pack;

  static const threshold = 0.75; // PRD F-07 AC2

  /// Lower case, look-alike digits to letters, letters only: "D4na Ki1at" → "danakilat".
  static String normalize(String s) {
    const swap = {
      '0': 'o',
      '1': 'i',
      '3': 'e',
      '4': 'a',
      '5': 's',
      '7': 't',
      '8': 'b',
    };
    final lower = s.toLowerCase().split('').map((c) => swap[c] ?? c).join();
    return lower.replaceAll(RegExp('[^a-z]'), '');
  }

  /// Short names are too easy to hit by chance ("Singa", "Pijar"): exact only.
  static bool fuzzyAllowed(String normalizedName) => normalizedName.length >= 6;

  static double similarity(String a, String b) {
    if (a.isEmpty || b.isEmpty) return 0;
    return 1 - _levenshtein(a, b) / (a.length > b.length ? a.length : b.length);
  }

  /// One signal: licensed (info only), look-alike, or not on the list.
  Signal check(String name, {double confidence = 1}) {
    final n = normalize(name);
    Lender? best;
    var bestScore = 0.0;
    for (final l in pack.lenders) {
      final target = normalize(l.name);
      final score = target == n
          ? 1.0
          : (fuzzyAllowed(target) ? similarity(n, target) : 0.0);
      if (score > bestScore) (best, bestScore) = (l, score);
    }
    final evidence = <String, Object?>{
      'name': name,
      if (pack.lendersAreSample) 'list': 'contoh (belum data resmi OJK)',
      if (pack.lendersSourceDate != null) 'list_date': pack.lendersSourceDate,
    };
    if (best != null && bestScore == 1) {
      return Signal(
        'INFO_LICENSED_LENDER',
        evidence: {
          ...evidence,
          'registered_as': best.name,
          'company': best.companyName,
        },
      );
    }
    if (best != null && bestScore >= threshold) {
      return Signal(
        'TXT_LENDER_LOOKALIKE',
        confidence: confidence,
        evidence: {
          ...evidence,
          'looks_like': best.name,
          'similarity': '${(bestScore * 100).round()}%',
        },
      );
    }
    return Signal(
      'TXT_UNLICENSED_LENDER',
      confidence: confidence,
      evidence: evidence,
    );
  }

  static int _levenshtein(String a, String b) {
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = [i, ...List.filled(b.length, 0)];
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        cur[j] = [
          prev[j] + 1,
          cur[j - 1] + 1,
          prev[j - 1] + cost,
        ].reduce((x, y) => x < y ? x : y);
      }
      prev = cur;
    }
    return prev[b.length];
  }
}
