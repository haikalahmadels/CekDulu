/// Indonesian date/time, local time zone: "3 Des 2026, 14.20".
String formatDateTime(DateTime t, {bool time = true}) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final l = t.toLocal();
  final date = '${l.day} ${months[l.month - 1]} ${l.year}';
  if (!time) return date;
  String two(int n) => n.toString().padLeft(2, '0');
  return '$date, ${two(l.hour)}.${two(l.minute)}';
}

/// Date for lists: the year only when it is not this year ("4 Des, 10.12").
String formatShortDateTime(DateTime t, {DateTime? now}) {
  final full = formatDateTime(t);
  final l = t.toLocal();
  return l.year == (now ?? DateTime.now()).year
      ? full.replaceFirst(' ${l.year}', '')
      : full;
}

/// Shortens a long subject in the middle so a file's extension and a link's
/// domain end stay visible: "Undangan_Pern…ikahan.apk".
/// shortcut: counts characters, not pixels; fine for one-line list titles.
String shortenMiddle(String s, {int max = 30}) {
  if (s.length <= max) return s;
  final tail = (max * .4).round();
  return '${s.substring(0, max - tail - 1)}…${s.substring(s.length - tail)}';
}
