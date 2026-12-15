/// Utilities for formatting, parsing, and stripping internal Daet links
/// (`daeri://daets/<id>`) so users can copy a Daet link and embed it inside
/// new Daets or Replies.
class DaetLinkParser {
  DaetLinkParser._();

  static const String schemePrefix = 'daeri://daets/';

  static final RegExp _linkRegex = RegExp(
    r'daeri://daets/([A-Za-z0-9_-]+)',
    caseSensitive: false,
  );

  /// Formats an internal link for the given Daet [entryId].
  static String format(String entryId) => '$schemePrefix$entryId';

  /// Extracts unique Daet IDs referenced in [text] in order of appearance.
  static List<String> extractIds(String text) {
    if (text.isEmpty) return const [];
    final seen = <String>{};
    final ids = <String>[];
    for (final match in _linkRegex.allMatches(text)) {
      final id = match.group(1);
      if (id != null && id.isNotEmpty && seen.add(id)) {
        ids.add(id);
      }
    }
    return ids;
  }

  /// Whether [text] contains at least one internal Daet link.
  static bool hasLinks(String text) => _linkRegex.hasMatch(text);

  /// Removes all internal Daet links from [text] and tidies redundant spacing.
  static String stripLinks(String text) {
    if (text.isEmpty || !_linkRegex.hasMatch(text)) return text;
    final stripped = text.replaceAll(_linkRegex, '');
    final lines = stripped
        .split('\n')
        .map((line) => line.replaceAll(RegExp(r' {2,}'), ' ').trimRight())
        .toList();
    // Collapse runs of blank lines left behind by link-only lines.
    final cleaned = <String>[];
    for (final line in lines) {
      if (line.trim().isEmpty) {
        if (cleaned.isNotEmpty && cleaned.last.isNotEmpty) {
          cleaned.add('');
        }
      } else {
        cleaned.add(line);
      }
    }
    while (cleaned.isNotEmpty && cleaned.last.isEmpty) {
      cleaned.removeLast();
    }
    return cleaned.join('\n').trim();
  }

  /// Removes a single [entryId] link occurrence from [text] cleanly.
  static String removeLink(String text, String entryId) {
    if (text.isEmpty || entryId.isEmpty) return text;
    final specific = RegExp(
      'daeri://daets/${RegExp.escape(entryId)}',
      caseSensitive: false,
    );
    final updated = text.replaceAll(specific, '');
    return updated
        .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}
