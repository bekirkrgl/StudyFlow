enum PlanRange { all, day, week }

DateTime calendarDay(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

bool matchesPlan(String day, DateTime selected, PlanRange period) {
  if (period == PlanRange.all) return true;
  final parsed = DateTime.tryParse(day);
  if (parsed == null) return false;
  final anchor = calendarDay(selected);
  final item = calendarDay(parsed);
  if (period == PlanRange.day) return item == anchor;
  final monday = anchor.subtract(Duration(days: anchor.weekday - 1));
  final offset = item.difference(monday).inDays;
  return offset >= 0 && offset < 7;
}

// API, SQL Server'daki UTC değerleri bazen saat dilimi olmadan döndürüyor.
DateTime? sessionUtc(Object? input) {
  final raw = input?.toString() ?? '';
  if (!raw.contains('T')) return null;
  final zoned = RegExp(r'(Z|[+-]\d\d:\d\d)$').hasMatch(raw);
  return DateTime.tryParse(zoned ? raw : '${raw}Z')?.toUtc();
}

String sessionLength(Object? from, Object? to) {
  final start = sessionUtc(from);
  final end = sessionUtc(to);
  if (start == null || end == null || !end.isAfter(start)) {
    return 'Süre bilinmiyor';
  }
  final elapsed = end.difference(start);
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(elapsed.inHours)}:${two(elapsed.inMinutes % 60)}:'
      '${two(elapsed.inSeconds % 60)}';
}
