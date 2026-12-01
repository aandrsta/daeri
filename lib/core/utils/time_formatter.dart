import 'package:intl/intl.dart';

/// Formats a [DateTime] into a compact relative timestamp (e.g., `Just now`,
/// `5m`, `2h`, `3d`, or `MMM d`), matching the timeline feed style.
String formatRelativeTime(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  return DateFormat('MMM d').format(dt);
}
