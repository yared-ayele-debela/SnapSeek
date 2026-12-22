import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/screenshot_album_finder.dart';

void main() {
  group('ScreenshotAlbumFinder', () {
    test('finds standard Screenshots album and ignores Recent/isAll', () {
      const albums = [
        ScreenshotAlbum(id: 'all', name: 'Recent', assetCount: 500, isAll: true),
        ScreenshotAlbum(id: 'cam', name: 'Camera', assetCount: 300),
        ScreenshotAlbum(id: 'ss', name: 'Screenshots', assetCount: 42),
      ];

      final match = ScreenshotAlbumFinder.findBestMatch(albums);
      expect(match?.id, 'ss');
    });

    test('matches localized Italian and European album names', () {
      const italian = [
        ScreenshotAlbum(id: 'cam', name: 'Fotocamera', assetCount: 100),
        ScreenshotAlbum(id: 'it', name: 'Schermate', assetCount: 18),
      ];
      expect(ScreenshotAlbumFinder.findBestMatch(italian)?.id, 'it');

      const french = [
        ScreenshotAlbum(id: 'fr', name: "Captures d'écran", assetCount: 12),
      ];
      expect(ScreenshotAlbumFinder.findBestMatch(french)?.id, 'fr');
    });

    test('falls back to Android relativePath when display name differs', () {
      const albums = [
        ScreenshotAlbum(
          id: 'cam',
          name: 'Camera',
          assetCount: 120,
          relativePath: 'DCIM/Camera/',
        ),
        ScreenshotAlbum(
          id: 'oem',
          name: 'My Captures',
          assetCount: 25,
          relativePath: 'DCIM/Screenshots/',
        ),
      ];

      expect(ScreenshotAlbumFinder.findBestMatch(albums)?.id, 'oem');
    });

    test('prefers system screenshots album (e.g. iOS smart album)', () {
      const albums = [
        ScreenshotAlbum(id: 'custom', name: 'Screenshots', assetCount: 50),
        ScreenshotAlbum(
          id: 'ios_smart',
          name: 'Screenshots',
          assetCount: 10,
          isSystemScreenshotsAlbum: true,
        ),
      ];

      expect(ScreenshotAlbumFinder.findBestMatch(albums)?.id, 'ios_smart');
    });

    test('prefers album with more assets when multiple screenshot folders exist', () {
      const albums = [
        ScreenshotAlbum(
          id: 'empty_pic',
          name: 'Screenshots',
          assetCount: 0,
          relativePath: 'Pictures/Screenshots/',
        ),
        ScreenshotAlbum(
          id: 'dcim_ss',
          name: 'Screenshots',
          assetCount: 84,
          relativePath: 'DCIM/Screenshots/',
        ),
      ];

      expect(ScreenshotAlbumFinder.findBestMatch(albums)?.id, 'dcim_ss');
    });

    test('returns null when no screenshot album is found', () {
      const albums = [
        ScreenshotAlbum(id: 'all', name: 'Recent', assetCount: 200, isAll: true),
        ScreenshotAlbum(id: 'cam', name: 'Camera', assetCount: 150),
        ScreenshotAlbum(id: 'wa', name: 'WhatsApp Images', assetCount: 50),
      ];

      expect(ScreenshotAlbumFinder.findBestMatch(albums), isNull);
    });
  });
}
