import '../entities/rules_pack.dart';
import '../entities/verdict.dart';

/// URL-structure rules that need no network (PRD F-04 AC5). The server sends the
/// same codes when online; RiskEngine keeps one per code.
class LinkLocalAnalyzer {
  const LinkLocalAnalyzer(this.pack);

  final RulesPack pack;

  static final _ipv4 = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$');

  /// Parses a link as typed by people ("bit.ly/x", "www.a.com").
  static Uri? parse(String link) {
    final withScheme = RegExp('^https?://', caseSensitive: false).hasMatch(link)
        ? link
        : 'http://$link';
    final uri = Uri.tryParse(withScheme);
    return (uri == null || uri.host.isEmpty) ? null : uri;
  }

  List<Signal> analyze(String link) {
    final uri = parse(link);
    if (uri == null) return const [];
    final host = uri.host.toLowerCase();
    final path = uri.path.toLowerCase();
    final out = <Signal>[];

    // No early return: an IP host can still carry a login path (COMBO_IP_LOGIN).
    if (_ipv4.hasMatch(host) || host.contains(':')) {
      out.add(Signal('LINK_IP_HOST', evidence: {'host': host}));
    }
    if (path.endsWith('.apk')) {
      out.add(Signal('LINK_APK_DOWNLOAD', evidence: {'path': path}));
    }
    if (pack
        .list('url_shorteners')
        .any((s) => host == s || host.endsWith('.$s'))) {
      out.add(Signal('LINK_SHORTENER', evidence: {'shortener': host}));
    }
    final tld = host.split('.').last;
    if (pack.list('risky_tlds').contains(tld)) {
      out.add(Signal('LINK_RISKY_TLD', evidence: {'tld': tld}));
    }
    // Non-ASCII letters or punycode in the host disguise look-alike domains.
    if (host.split('.').any((l) => l.startsWith('xn--')) ||
        host.runes.any((r) => r > 127) ||
        host.contains('%')) {
      out.add(Signal('LINK_HOMOGRAPH', evidence: {'domain': host}));
    }
    // PRD F-07 for links: a loan-sounding domain that is not a licensed
    // lender's site (OJK list) nor a known brand's (e.g. dana.id).
    final loanWord = pack
        .list('loan_domain_keywords')
        .where(host.contains)
        .firstOrNull;
    if (loanWord != null && !_isKnownSite(host)) {
      out.add(
        Signal(
          'LINK_LOAN_UNLICENSED',
          evidence: {'domain': host, 'keyword': loanWord},
        ),
      );
    }
    for (final word in pack.list('credential_path_keywords')) {
      if (path.contains(word)) {
        out.add(
          Signal(
            'LINK_CREDENTIAL_PATH',
            evidence: {'keyword': word, 'path': path},
          ),
        );
        break;
      }
    }
    return out;
  }

  /// Same site either way round: "danamas.co.id" vs "p2p.danamas.co.id".
  bool _isKnownSite(String host) {
    final sites = [
      for (final l in pack.lenders)
        if (l.website != null) parse(l.website!)?.host.toLowerCase(),
      for (final b in pack.brands) ...b.officialDomains,
    ];
    return sites.nonNulls
        .map((s) => s.startsWith('www.') ? s.substring(4) : s)
        .any((s) => host == s || host.endsWith('.$s') || s.endsWith('.$host'));
  }
}
