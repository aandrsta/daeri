import 'package:intl/intl.dart';

/// Formats a [DateTime] into a compact relative timestamp (e.g., `just now`,
/// `5m`, `2h`, `3d`, or `mmm d`), matching the timeline feed style.
String formatRelativeTime(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  return DateFormat('MMM d').format(dt);
}

/// Formats a [DateTime] as a canonical `yyyy-MM-dd` storage/lookup key.
String formatDateKey(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

/// Formats a [DateTime] as lowercase short date, e.g. `dec 6`.
String formatShortDate(DateTime dt) =>
    DateFormat('MMM d').format(dt).toLowerCase();

/// Formats a [DateTime] as lowercase medium date, e.g. `dec 6, 2026`.
String formatMediumDate(DateTime dt) =>
    DateFormat('MMM d, yyyy').format(dt).toLowerCase();

/// Formats a [DateTime] as lowercase month and year, e.g. `dec 2026` or `december 2026`.
String formatMonthYear(DateTime dt, {bool fullMonth = false}) =>
    DateFormat(fullMonth ? 'MMMM yyyy' : 'MMM yyyy').format(dt).toLowerCase();

/// Returns the Monday (00:00) of the ISO-style Monday–Sunday week containing [dt].
DateTime startOfWeek(DateTime dt) {
  final normalized = DateTime(dt.year, dt.month, dt.day);
  return normalized.subtract(Duration(days: normalized.weekday - DateTime.monday));
}

/// Returns the Sunday (00:00) of the Monday–Sunday week containing [dt].
DateTime endOfWeek(DateTime dt) => startOfWeek(dt).add(const Duration(days: 6));

/// Canonical weekly storage key: Monday's `yyyy-MM-dd` (e.g. `2026-12-07`).
String formatWeekKey(DateTime dt) => formatDateKey(startOfWeek(dt));

/// Formats a Monday–Sunday week range in lowercase, e.g. `7–13 dec 2026` or `30 nov–6 dec 2026`.
String formatWeekRange(DateTime dateInWeek, {bool includeYear = true}) {
  final start = startOfWeek(dateInWeek);
  final end = start.add(const Duration(days: 6));
  final startMonth = DateFormat('MMM').format(start).toLowerCase();
  final endMonth = DateFormat('MMM').format(end).toLowerCase();

  if (start.year != end.year) {
    return '${start.day} $startMonth ${start.year}–${end.day} $endMonth ${end.year}';
  }
  final yearSuffix = includeYear ? ' ${end.year}' : '';
  if (start.month == end.month) {
    return '${start.day}–${end.day} $endMonth$yearSuffix';
  }
  return '${start.day} $startMonth–${end.day} $endMonth$yearSuffix';
}
