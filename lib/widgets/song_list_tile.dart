import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../models/song_model.dart';

class SongListTile extends StatelessWidget {
  final SongModel song;
  final int? index;
  final VoidCallback onTap;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onDownload;
  final bool isDownloaded;
  final bool isDownloading;

  const SongListTile({
    super.key,
    required this.song,
    this.index,
    required this.onTap,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.onEdit,
    this.onDelete,
    this.onDownload,
    this.isDownloaded = false,
    this.isDownloading = false,
  });

  String _formatDuration(Duration duration) {
    if (duration <= Duration.zero) return '--:--';
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  Widget _menuLabel(IconData icon, String label, {Color? color}) {
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Text(label, style: TextStyle(color: color)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ), // Increased vertical padding
        leading: Stack(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.secondary,
                  ],
                ),
                borderRadius: BorderRadius.circular(8),
                image: song.coverUrl != null
                    ? DecorationImage(
                        image: NetworkImage(song.coverUrl!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: song.coverUrl == null
                  ? Center(
                      child: Icon(
                        Icons.music_note,
                        color: AppColors.lightBackground,
                        size: 24, // Fixed size
                      ),
                    )
                  : null,
            ),
            if (song.isLocal)
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    size: 8, // Reduced size
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
        title: Text(
          song.title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 14, // Fixed font size
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          _formatDuration(song.duration),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.primary,
            fontSize: 11, // Fixed font size
          ),
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Song options',
          icon: Icon(
            Icons.more_vert,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          onSelected: (action) {
            switch (action) {
              case 'download':
                onDownload?.call();
                break;
              case 'favorite':
                onToggleFavorite?.call();
                break;
              case 'edit':
                onEdit?.call();
                break;
              case 'delete':
                onDelete?.call();
                break;
            }
          },
          itemBuilder: (context) => [
            if (onDownload != null || isDownloaded || isDownloading)
              PopupMenuItem(
                value: 'download',
                enabled: !isDownloaded && !isDownloading && onDownload != null,
                child: _menuLabel(
                  isDownloaded ? Icons.download_done : Icons.download_outlined,
                  isDownloading
                      ? 'Downloading…'
                      : isDownloaded
                      ? 'Available offline'
                      : 'Download audio',
                ),
              ),
            if (onToggleFavorite != null)
              PopupMenuItem(
                value: 'favorite',
                child: _menuLabel(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  isFavorite ? 'Remove from favorites' : 'Add to favorites',
                ),
              ),
            if (onEdit != null)
              PopupMenuItem(
                value: 'edit',
                child: _menuLabel(Icons.edit_outlined, 'Edit song'),
              ),
            if (onDelete != null) ...[
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'delete',
                child: _menuLabel(
                  Icons.delete_outline,
                  'Delete song',
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
