/// Finds links in free text (PRD F-08 AC2). Pure Dart.
// shortcut: links only; phone and bank-account extraction arrive with M3.
class EntityExtractor {
  const EntityExtractor();

  static const maxLinks = 10; // API.md §8 limit per batch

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

  List<String> links(String text) {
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
      if (out.length == maxLinks) break;
    }
    return out.toList();
  }
}
