import '../analyzers/lender_matcher.dart';
import '../entities/identifier.dart';
import '../entities/rules_pack.dart';
import '../entities/verdict.dart';
import 'found_entity.dart';

/// Finds links, phone numbers, bank accounts, e-wallets and lender names in
/// free text or OCR output (PRD F-06 AC2, F-08 AC2). Pure Dart.
class EntityExtractor {
  const EntityExtractor([this.pack]);

  /// Needed for numbers and lenders (institutions, keywords, lender list).
  final RulesPack? pack;

  static const maxItems = 10; // API.md §8 limit per batch and kind

  /// TLDs accepted for links written without "http" or "www" (e.g. "bit.ly/abc"),
  /// so text like "a.n." or "Rp.50.000" is not taken for a link.
  static const _bareTlds = {
    'com',
    'id',
    'net',
    'org',
    'info',
    'biz',
    'co',
    'io',
    'me',
    'ly',
    'cc',
    'tk',
    'ml',
    'ga',
    'cf',
    'gq',
    'xyz',
    'top',
    'icu',
    'click',
    'buzz',
    'site',
    'online',
    'link',
    'live',
    'shop',
    'store',
    'app',
    'dev',
    'page',
    'vip',
    'win',
    'bid',
    'rest',
    'cfd',
    'sbs',
    'lol',
    'monster',
    'cyou',
    'my',
    'sg',
    'ws',
    'su',
    'gl',
    'gd',
    'to',
    'at',
  };

  static final _url = RegExp(
    r'''(?:https?://|www\.)[^\s<>"'`]+|(?<![@\w.-])(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+([a-z]{2,})(?::\d{2,5})?(?:/[^\s<>"'`]*)?''',
    caseSensitive: false,
  );

  /// Mobile numbers: 08…, 628…, +628… with common separators.
  static final _phone = RegExp(
    r'(?<![\d+])(?:\+?62|0)\s?8[1-9](?:[\s.-]?\d){6,11}(?!\d)',
  );

  /// Account-like digit runs (8–16 digits, spaces or dashes allowed).
  static final _digits = RegExp(r'(?<![\d+])\d(?:[\s.-]?\d){7,15}(?!\d)');

  static final _appName = RegExp(
    r'\b[A-Z][a-z0-9]+(?:[A-Z][a-z0-9]+)+\b',
  ); // DanaKilat
  // The keyword may be any case; the name after it must be capitalised.
  static final _afterAppWord = RegExp(
    r'\b(?:[Aa]plikasi|APLIKASI|[Aa]pp|APK|[Aa]pk|[Pp]injol|PINJOL|[Dd]ownload|[Uu]nduh)\s+([A-Z]\w+(?:\s[A-Z]\w+)?)',
  );

  /// Well-known apps that show up in loan ads but are not lenders.
  static const _notLenders = {
    'whatsapp',
    'youtube',
    'instagram',
    'facebook',
    'tiktok',
    'telegram',
    'playstore',
    'googleplay',
    'appstore',
    'google',
    'android',
    'iphone',
    'cekdulu',
    // Loan-ad vocabulary that resembles licensed names ("Pinjaman" ≈ "PinjamanGo").
    'pinjaman',
    'pinjam',
    'pinjol',
    'dana',
    'danacair',
    'kredit',
    'modal',
    'cair',
    'cepat', 'uang', 'duit', 'bunga', 'cicil', 'cicilan', 'limit', 'tunai',
    'syariah', 'mekar', 'alami', 'singa', 'boost', 'pijar', 'komunal', 'daftar',
    'download', 'unduh', 'aplikasi', 'promo', 'gratis', 'hubungi', 'info',
  };

  List<String> links(String text) {
    // OCR (PRD §10.2) breaks lines after a hyphen ("bca-tarif-\nbaru.click")
    // and reads a space after a dot ("rupiahkilat. app/apk").
    text = text
        .replaceAll(RegExp(r'(?<=[a-z0-9])-\n(?=[a-z0-9])'), '-')
        .replaceAllMapped(
          RegExp(r'(?<=[a-z0-9])\. ([a-z]{2,8})(?=/)'),
          (m) => _bareTlds.contains(m[1]) ? '.${m[1]}' : m[0]!,
        );
    final out = <String>{};
    for (final m in _url.allMatches(text)) {
      var link = m.group(0)!;
      final explicit = RegExp(
        '^(https?://|www\\.)',
        caseSensitive: false,
      ).hasMatch(link);
      if (!explicit && !_bareTlds.contains(m.group(1)!.toLowerCase())) continue;
      link = link.replaceFirst(RegExp(r'''[.,;:!?)\]}'"]+$'''), '');
      if (link.length > 4) out.add(link);
      if (out.length == maxItems) break;
    }
    return out.toList();
  }

  List<FoundEntity> extract(String text) => [
    for (final l in links(text)) FoundLink(l),
    ...identifiers(text),
    ...lenders(text),
  ];

  List<FoundIdentifier> identifiers(String text) {
    final pack = this.pack;
    if (pack == null) return const [];
    final lower = text.toLowerCase();
    final found = <String, FoundIdentifier>{};
    final phoneSpans = <(int, int)>[];

    for (final m in _phone.allMatches(text)) {
      phoneSpans.add((m.start, m.end));
      // A phone right after an e-wallet name is that e-wallet's account, unless
      // it is labelled as a contact ("WA 0812…"): "dana" is also a common word.
      final before = lower.substring(m.start < 15 ? 0 : m.start - 15, m.start);
      final contact = RegExp(r'\b(wa|whatsapp|telp|tlp|hp|call|sms|hubungi)\b')
          .hasMatch(before);
      final wallet = contact
          ? null
          : _nearestInstitution(lower, m.start, banks: false, window: 15);
      final ref = wallet != null
          ? IdentifierNormalizer.normalize(
              EntityType.ewallet,
              m.group(0)!,
              institution: wallet,
            )
          : IdentifierNormalizer.normalize(EntityType.phone, m.group(0)!);
      if (ref != null) found[ref.normalized] = FoundIdentifier(ref);
    }

    final accountWords = pack.list('account_context_keywords');
    for (final m in _digits.allMatches(text)) {
      if (phoneSpans.any((p) => m.start < p.$2 && p.$1 < m.end)) continue;
      final around = lower.substring(
        m.start < 50 ? 0 : m.start - 50,
        m.end + 50 > lower.length ? lower.length : m.end + 50,
      );
      final bank = _nearestInstitution(lower, m.start, banks: true, window: 50);
      if (bank == null ||
          !(accountWords.any(around.contains) ||
              bank.keywords.any(around.contains))) {
        continue;
      }
      final ref = IdentifierNormalizer.normalize(
        EntityType.bankAccount,
        m.group(0)!,
        institution: bank,
      );
      if (ref != null) found[ref.normalized] = FoundIdentifier(ref);
    }
    return found.values.take(maxItems).toList();
  }

  /// Lender names, only when the text talks about loans.
  List<FoundLender> lenders(String text) {
    final pack = this.pack;
    if (pack == null) return const [];
    final lower = text.toLowerCase();
    if (!pack.list('lending_context_keywords').any(lower.contains)) {
      return const [];
    }

    final names = <String>{};
    // Names on the licensed list, also when slightly misspelled.
    final words = text
        .split(RegExp(r'[^\w]+'))
        .where((w) => w.isNotEmpty)
        .toList();
    for (final l in pack.lenders) {
      final size = l.name.split(' ').length;
      final target = LenderMatcher.normalize(l.name);
      for (var i = 0; i + size <= words.length; i++) {
        final candidate = words.sublist(i, i + size).join(' ');
        // Several licensed names are everyday words ("cicil", "Mekar", "Alami"):
        // only capitalised words count as names.
        if (!RegExp('^[A-Z]').hasMatch(candidate)) continue;
        final key = LenderMatcher.normalize(candidate);
        if (key == target ||
            (LenderMatcher.fuzzyAllowed(target) &&
                LenderMatcher.similarity(key, target) >=
                    LenderMatcher.threshold)) {
          names.add(candidate);
        }
      }
    }
    // App-like names that are not on the list: "DanaKilat", "aplikasi Cair Cepat".
    names
      ..addAll(_appName.allMatches(text).map((m) => m.group(0)!))
      ..addAll(_afterAppWord.allMatches(text).map((m) => m.group(1)!));

    // Keep one spelling per normalized name; drop names of banks and e-wallets.
    final byKey = <String, String>{};
    for (final n in names) {
      final key = LenderMatcher.normalize(n);
      if (key.length < 4 ||
          _notLenders.contains(key) ||
          pack.institutions.any((i) => i.keywords.contains(key)) ||
          pack.brands.any((b) => b.keywords.contains(key))) {
        continue;
      }
      byKey.putIfAbsent(key, () => n);
    }
    return [for (final n in byKey.values.take(maxItems)) FoundLender(n)];
  }

  Institution? _nearestInstitution(
    String lower,
    int at, {
    required bool banks,
    required int window,
  }) {
    final from = at < window ? 0 : at - window;
    final before = lower.substring(from, at);
    final after = lower.substring(at, (at + window).clamp(0, lower.length));
    Institution? best;
    var bestDistance = 1 << 30;
    for (final i in pack!.institutions.where((i) => i.isBank == banks)) {
      for (final k in i.keywords) {
        final re = RegExp('\\b${RegExp.escape(k)}\\b');
        final b = re.allMatches(before).lastOrNull;
        if (b != null && before.length - b.end < bestDistance) {
          (best, bestDistance) = (i, before.length - b.end);
        }
        final a = re.firstMatch(after);
        if (banks && a != null && a.start < bestDistance) {
          (best, bestDistance) = (i, a.start);
        }
      }
    }
    return best;
  }
}
