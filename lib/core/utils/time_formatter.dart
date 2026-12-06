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
