/// Rules pack (API.md §7 `GET /rules/pack`). Pure Dart.
class SignalRule {
  const SignalRule({
    required this.code,
    required this.title,
    required this.explanation,
    required this.technicalNote,
    required this.weight,
    required this.override,
    required this.modus,
  });

  final String code;
  final String title;
  final String explanation;
  final String technicalNote;
  final double weight;
  final bool override;
  final List<String> modus;

  factory SignalRule.fromJson(Map<String, dynamic> j) => SignalRule(
    code: j['code'] as String,
    title: j['title'] as String,
    explanation: j['explanation'] as String,
    technicalNote: (j['technical_note'] as String?) ?? '',
    weight: (j['weight'] as num).toDouble(),
    override: (j['override'] as bool?) ?? false,
    modus: _strings(j['modus']),
  );
}

class ComboRule {
  const ComboRule({
    required this.code,
    required this.title,
    required this.explanation,
    required this.weight,
    required this.allOf,
    required this.modus,
  });

  final String code;
  final String title;
  final String explanation;
  final double weight;

  /// AND of OR-groups: every group needs at least one present code.
  final List<List<String>> allOf;
  final List<String> modus;

  factory ComboRule.fromJson(Map<String, dynamic> j) => ComboRule(
    code: j['code'] as String,
    title: j['title'] as String,
    explanation: j['explanation'] as String,
    weight: (j['weight'] as num).toDouble(),
    allOf: [for (final g in j['all_of'] as List) _strings(g)],
    modus: _strings(j['modus']),
  );
}

class Brand {
  const Brand({
    required this.name,
    required this.keywords,
    required this.officialPackages,
    this.officialDomains = const [],
  });

  final String name;
  final List<String> keywords;
  final List<String> officialPackages;
  final List<String> officialDomains;

  factory Brand.fromJson(Map<String, dynamic> j) => Brand(
    name: j['name'] as String,
    keywords: _strings(j['keywords']),
    officialPackages: _strings(j['official_packages']),
    officialDomains: _strings(j['official_domains']),
  );
}

class ModusInfo {
  const ModusInfo({
    required this.code,
    required this.title,
    required this.summary,
    this.characteristics,
    this.prevention,
    this.ifVictim,
    this.exampleMessage,
  });

  final String code;
  final String title;
  final String summary;
  final String? characteristics;
  final String? prevention;
  final String? ifVictim;

  /// Always fictional (PRD F-15 AC1).
  final String? exampleMessage;

  factory ModusInfo.fromJson(Map<String, dynamic> j) => ModusInfo(
    code: j['code'] as String,
    title: j['title'] as String,
    summary: (j['summary'] as String?) ?? '',
    characteristics: j['characteristics'] as String?,
    prevention: j['prevention'] as String?,
    ifVictim: j['if_victim'] as String?,
    exampleMessage: j['example_message'] as String?,
  );
}

class TextPattern {
  TextPattern(this.signal, List<String> patterns)
    : patterns = [
        for (final p in patterns)
          RegExp(p, caseSensitive: false, unicode: true),
      ];

  final String signal;
  final List<RegExp> patterns;
}

class Institution {
  const Institution({
    required this.code,
    required this.shortName,
    required this.isBank,
    this.minLength,
    this.maxLength,
    this.keywords = const [],
  });

  final String code;
  final String shortName;
  final bool isBank;
  final int? minLength;
  final int? maxLength;
  final List<String> keywords;

  factory Institution.fromJson(Map<String, dynamic> j) {
    final len = j['account_length'] as Map<String, dynamic>?;
    return Institution(
      code: j['code'] as String,
      shortName: j['short_name'] as String,
      isBank: j['type'] == 'bank',
      minLength: len?['min'] as int?,
      maxLength: len?['max'] as int?,
      keywords: _strings(j['ocr_keywords']),
    );
  }
}

/// Official checker or reporting site (cekrekening.id, aduannomor.id, …).
class ReportChannel {
  const ReportChannel(this.name, this.url, this.appliesTo);

  final String name;
  final String url;

  /// API identifier types: phone, bank_account, ewallet
  final List<String> appliesTo;
}

class Lender {
  const Lender(this.name, this.companyName, {this.website});

  final String name;
  final String? companyName;
  final String? website;
}

class RulesPack {
  const RulesPack({
    required this.version,
    this.checksum,
    required this.caution,
    required this.danger,
    required this.overrideMin,
    required this.signals,
    required this.combos,
    required this.lureKeywords,
    required this.lureModus,
    required this.brands,
    required this.modus,
    this.textPatterns = const [],
    this.lists = const {},
    this.institutions = const [],
    this.lenders = const [],
    this.lendersSourceDate,
    this.lendersAreSample = false,
    this.reportChannels = const [],
  });

  final String version;

  /// SHA-256 of a server-published pack; null for the bundled asset.
  final String? checksum;
  final int caution;
  final int danger;
  final int overrideMin;
  final Map<String, SignalRule> signals;
  final List<ComboRule> combos;
  final List<String> lureKeywords;
  final Map<String, String> lureModus;
  final List<Brand> brands;
  final Map<String, ModusInfo> modus;
  final List<TextPattern> textPatterns;

  /// `keyword_lists`: risky_tlds, url_shorteners, credential_path_keywords, …
  final Map<String, List<String>> lists;

  List<String> list(String name) => lists[name] ?? const [];

  final List<Institution> institutions;
  final List<Lender> lenders;
  final String? lendersSourceDate;

  /// True until the official OJK list is imported (M5).
  final bool lendersAreSample;

  final List<ReportChannel> reportChannels;

  Institution? institution(String code) =>
      institutions.where((i) => i.code == code).firstOrNull;

  factory RulesPack.fromJson(Map<String, dynamic> j) {
    final t = j['thresholds'] as Map<String, dynamic>;
    final lists = (j['keyword_lists'] as Map<String, dynamic>?) ?? const {};
    return RulesPack(
      version: j['version'] as String,
      checksum: j['checksum'] as String?,
      caution: t['caution'] as int,
      danger: t['danger'] as int,
      overrideMin: t['override_min'] as int,
      signals: {
        for (final s in j['signals'] as List)
          (s['code'] as String): SignalRule.fromJson(s as Map<String, dynamic>),
      },
      combos: [
        for (final c in (j['combos'] as List?) ?? const [])
          ComboRule.fromJson(c as Map<String, dynamic>),
      ],
      lureKeywords: _strings(lists['lure_keywords']),
      lists: {for (final e in lists.entries) e.key: _strings(e.value)},
      institutions: [
        for (final i in (j['institutions'] as List?) ?? const [])
          Institution.fromJson(i as Map<String, dynamic>),
      ],
      lenders: [
        for (final l in ((j['lenders'] as Map?)?['items'] as List?) ?? const [])
          Lender(
            l['name'] as String,
            l['company_name'] as String?,
            website: l['website'] as String?,
          ),
      ],
      lendersSourceDate: (j['lenders'] as Map?)?['source_date'] as String?,
      lendersAreSample: ((j['lenders'] as Map?)?['sample'] as bool?) ?? false,
      reportChannels: [
        for (final c in (j['report_channels'] as List?) ?? const [])
          ReportChannel(
            c['name'] as String,
            c['url'] as String,
            _strings(c['applies_to']),
          ),
      ],
      textPatterns: [
        for (final t in (j['text_patterns'] as List?) ?? const [])
          TextPattern(t['signal'] as String, _strings(t['patterns'])),
      ],
      lureModus: {
        for (final e
            in ((j['lure_modus'] as Map<String, dynamic>?) ?? const {}).entries)
          e.key: e.value as String,
      },
      brands: [
        for (final b in (j['brands'] as List?) ?? const [])
          Brand.fromJson(b as Map<String, dynamic>),
      ],
      modus: {
        for (final m in (j['modus'] as List?) ?? const [])
          (m['code'] as String): ModusInfo.fromJson(m as Map<String, dynamic>),
      },
    );
  }
}

List<String> _strings(Object? v) =>
    v == null ? const [] : [for (final s in v as List) s as String];
