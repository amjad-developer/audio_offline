
import 'package:audio_pro/core/theme/app_theme.dart';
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

  const SongListTile({
    super.key,
    required this.song,
    this.index,
    required this.onTap,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.onEdit,
    this.onDelete
  });

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), // Increased vertical padding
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
                child:  Icon(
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
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onToggleFavorite != null)
              IconButton(
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? Colors.red : theme.colorScheme.primary,
                  size: 20, // Fixed size
                ),
                onPressed: onToggleFavorite,
                constraints: const BoxConstraints(
                  minWidth: 32, // Added constraints
                  minHeight: 32,
                ),
                padding: EdgeInsets.zero,
              ),
            if (onEdit != null)
              IconButton(
                icon: Icon(
                  Icons.edit,
                  color: theme.colorScheme.primary,
                  size: 20, // Fixed size
                ),
                onPressed: onEdit,
                constraints: const BoxConstraints(
                  minWidth: 32, // Added constraints
                  minHeight: 32,
                ),
                padding: EdgeInsets.zero,
              ),
            if(onDelete != null)
              IconButton(
                icon: Icon(
                  Icons.delete,
                  color: theme.colorScheme.primary,
                  size: 20, // Fixed size
                ),
                onPressed: onDelete,
                constraints: const BoxConstraints(
                  minWidth: 32, // Added constraints
                  minHeight: 32,
                ),
                padding: EdgeInsets.zero,
              ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}