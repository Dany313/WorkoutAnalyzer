const _weekdays = ['lun', 'mar', 'mer', 'gio', 'ven', 'sab', 'dom'];
const _months = ['gen', 'feb', 'mar', 'apr', 'mag', 'giu', 'lug', 'ago', 'set', 'ott', 'nov', 'dic'];

/// 80.0 -> "80", 82.5 -> "82.5", 82.25 -> "82.25"
String formatNumber(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  final s = value.toStringAsFixed(2);
  return s.endsWith('0') ? s.substring(0, s.length - 1) : s;
}

String two(int n) => n.toString().padLeft(2, '0');

/// 12/10/2026
String formatDate(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';

/// lun 12/10/2026
String formatDateWithWeekday(DateTime d) => '${_weekdays[d.weekday - 1]} ${formatDate(d)}';

/// 12 ott
String formatShortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

/// 90 -> "90 s", 120 -> "2 min", 150 -> "2:30 min"
String formatRest(int seconds) {
  if (seconds < 120) return '$seconds s';
  final m = seconds ~/ 60, s = seconds % 60;
  return s == 0 ? '$m min' : '$m:${two(s)} min';
}
