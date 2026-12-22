import 'package:flutter/material.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';

class AlbumPickerSheet extends StatelessWidget {
  const AlbumPickerSheet({
    required this.albums,
    required this.selectedAlbumId,
    required this.onSelected,
    super.key,
  });

  final List<ScreenshotAlbum> albums;
  final String? selectedAlbumId;
  final ValueChanged<ScreenshotAlbum> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              'Choose screenshot folder',
              style: theme.textTheme.titleMedium,
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: albums.length,
              itemBuilder: (context, index) {
                final album = albums[index];
                final isSelected = album.id == selectedAlbumId;
                final subtitle = album.relativePath != null &&
                        album.relativePath!.isNotEmpty
                    ? '${album.assetCount} photos · ${album.relativePath}'
                    : '${album.assetCount} photos';

                return ListTile(
                  leading: Icon(
                    album.isAll
                        ? Icons.photo_library_outlined
                        : Icons.folder_outlined,
                  ),
                  title: Text(album.name),
                  subtitle: Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: isSelected
                      ? Icon(
                          Icons.check,
                          color: theme.colorScheme.primary,
                        )
                      : null,
                  onTap: () {
                    Navigator.of(context).pop();
                    onSelected(album);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
