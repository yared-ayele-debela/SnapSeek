/// Safely converts raw user search input into an SQLite FTS5 `MATCH` query
/// with prefix matching (`*`) and full protection against FTS5 syntax errors.
abstract final class FtsQueryBuilder {
  static final RegExp _tokenPattern = RegExp(r'[\p{L}\p{N}]+', unicode: true);

  /// Default sentinel markers wrapped around matched terms by FTS5 `snippet()`.
  static const String defaultHighlightStart = '\uE000';
  static const String defaultHighlightEnd = '\uE001';

  /// Escapes [rawInput] into a valid FTS5 prefix query, e.g.:
  /// `'caffè "totale"'` -> `'"caffè"* "totale"*'`.
  ///
  /// Returns `null` when [rawInput] contains no searchable letters or digits,
  /// so callers can skip executing an empty FTS5 `MATCH` query.
  static String? build(String rawInput) {
    final matches = _tokenPattern.allMatches(rawInput);
    final tokens = <String>[];

    for (final match in matches) {
      final token = match.group(0);
      if (token != null && token.isNotEmpty) {
        // Double-quoting every token ensures FTS5 keywords like AND, OR, NOT,
        // and NEAR are treated as literal search terms.
        final escaped = token.replaceAll('"', '""');
        tokens.add('"$escaped"*');
      }
    }

    if (tokens.isEmpty) {
      return null;
    }

    return tokens.join(' ');
  }
}
