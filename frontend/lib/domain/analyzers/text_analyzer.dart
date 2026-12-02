import '../entities/rules_pack.dart';
import '../entities/verdict.dart';

/// Scam-pattern matching on message text (PRD §7.3 D, F-08). Pure Dart.
class TextAnalyzer {
  const TextAnalyzer(this.pack);

  final RulesPack pack;

  /// "Jangan berikan kode OTP" is advice, not a request.
  static final _negation = RegExp(
    r'(jangan|jgn|tidak\s+boleh|dilarang|tidak\s+pernah)\W+(\w+\W+){0,2}$',
    caseSensitive: false,
  );

  /// One signal per pattern group; evidence holds the matched phrase and its
  /// position so the result screen can highlight it.
  List<Signal> analyze(String text) {
    final out = <Signal>[];
    for (final group in pack.textPatterns) {
      Match? hit;
      for (final re in group.patterns) {
        for (final m in re.allMatches(text)) {
          final before = text.substring(
            m.start < 40 ? 0 : m.start - 40,
            m.start,
          );
          if (_negation.hasMatch(before)) continue;
          hit = m;
          break;
        }
        if (hit != null) break;
      }
      if (hit != null) {
        out.add(
          Signal(
            group.signal,
            evidence: {
              'match': hit.group(0),
              'start': hit.start,
              'end': hit.end,
            },
          ),
        );
      }
    }
    return out;
  }
}
