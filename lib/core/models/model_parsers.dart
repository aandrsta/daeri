import 'dart:convert';

List<String> parseJsonStringList(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  if (raw.startsWith('[')) {
    try {
      return List<String>.from(jsonDecode(raw));
    } catch (_) {
      return const [];
    }
  }
  return [raw];
}

int? parseHmToMinutes(String? hm) {
  if (hm == null || hm.isEmpty) return null;
  final parts = hm.split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
    return null;
  }
  return h * 60 + m;
}