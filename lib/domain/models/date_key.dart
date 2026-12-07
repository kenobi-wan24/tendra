/// Calendar dates (no time) stored as text: `yyyy-MM-dd`.
///
/// CLAUDE.md: the exam date is a calendar-day deadline, stored as
/// `yyyy-MM-dd` so time zones can never shift it to another day.
abstract final class DateKey {
  /// 2026-12-07 → "2026-12-07".
  static String format(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// "2026-12-07" → DateTime(2026, 12, 7). Returns null if the text is not a
  /// valid date.
  static DateTime? tryParse(String? text) {
    if (text == null) return null;
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final date = DateTime(year, month, day);
    // Reject impossible dates such as 2026-02-31.
    if (date.month != month || date.day != day) return null;
    return date;
  }

  /// Midnight at the start of [time]'s day.
  static DateTime dateOnly(DateTime time) =>
      DateTime(time.year, time.month, time.day);
}
