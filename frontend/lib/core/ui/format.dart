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
