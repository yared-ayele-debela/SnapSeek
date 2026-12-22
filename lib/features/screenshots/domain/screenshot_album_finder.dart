import 'package:snapseek/features/screenshots/domain/gallery_models.dart';

/// Pure Dart heuristics to locate the Screenshots folder across Android OEMs,
/// localized devices, and iOS smart albums.
abstract final class ScreenshotAlbumFinder {
  static const Set<String> _exactNames = {
    'screenshots',
    'screenshot',
    'screen shots',
    'screen shot',
    'schermate',
    'catture schermo',
    'catture di schermo',
    'capturas de pantalla',
    'captures decran',
    'bildschirmfotos',
    'capturas de tela',
  };

  static const List<String> _substringHints = [
    'screenshot',
    'schermate',
    'bildschirmfoto',
  ];

  /// Returns the best matching screenshots album, or `null` if no folder
  /// looks like a screenshots album (so the UI can ask the user to pick one).
  static ScreenshotAlbum? findBestMatch(List<ScreenshotAlbum> albums) {
    final candidates = albums.where((album) => !album.isAll).toList();
    if (candidates.isEmpty) {
      return null;
    }

    ScreenshotAlbum? best;
    var bestRank = 999;

    for (final album in candidates) {
      final rank = _matchRank(album);
      if (rank == null) {
        continue;
      }

      if (best == null ||
          rank < bestRank ||
          (rank == bestRank && album.assetCount > best.assetCount)) {
        best = album;
        bestRank = rank;
      }
    }

    return best;
  }

  static int? _matchRank(ScreenshotAlbum album) {
    // Priority 1: Platform-reported system Screenshots album (e.g. iOS Smart Album).
    if (album.isSystemScreenshotsAlbum) {
      return 0;
    }

    // Priority 2: Exact normalized album name match (English + common locales).
    final normalizedName = _normalize(album.name);
    if (_exactNames.contains(normalizedName)) {
      return 1;
    }

    // Priority 3: Android relative path ending in /screenshots (e.g. DCIM/Screenshots, Pictures/Screenshots).
    final path = album.relativePath;
    if (path != null && _isScreenshotsPath(path)) {
      return 2;
    }

    // Priority 4: Partial name hint match.
    for (final hint in _substringHints) {
      if (normalizedName.contains(hint)) {
        return 3;
      }
    }

    return null;
  }

  static bool _isScreenshotsPath(String rawPath) {
    final segments = rawPath
        .toLowerCase()
        .replaceAll('\\', '/')
        .split('/')
        .where((s) => s.isNotEmpty)
        .toList();
    if (segments.isEmpty) {
      return false;
    }
    final last = _normalize(segments.last);
    return _exactNames.contains(last);
  }

  static String _normalize(String input) {
    final lower = input.toLowerCase().trim();
    const replacements = {
      'à': 'a',
      'á': 'a',
      'â': 'a',
      'ä': 'a',
      'è': 'e',
      'é': 'e',
      'ê': 'e',
      'ë': 'e',
      'ì': 'i',
      'í': 'i',
      'î': 'i',
      'ï': 'i',
      'ò': 'o',
      'ó': 'o',
      'ô': 'o',
      'ö': 'o',
      'ù': 'u',
      'ú': 'u',
      'û': 'u',
      'ü': 'u',
    };

    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final char = String.fromCharCode(rune);
      if (replacements.containsKey(char)) {
        buffer.write(replacements[char]);
      } else if (RegExp(r'[a-z0-9 ]').hasMatch(char)) {
        buffer.write(char);
      } else if (char == '_' || char == '-') {
        buffer.write(' ');
      }
    }

    return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
