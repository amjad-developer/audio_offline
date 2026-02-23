import 'package:flutter/material.dart';
import '../models/song_model.dart';

class FeaturedSongCard extends StatelessWidget {
  final SongModel song;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;

  const FeaturedSongCard({
    super.key,
    required this.song,
    required this.onTap,
    this.onEdit,
    this.onDelete,
    this.isFavorite = false,
    this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 140, // Reduced from 150
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12), // Reduced from 16
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 6, // Reduced from 8
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image with overlay
            Stack(
              children: [
                Container(
                  height: 110, // Reduced from 120
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12), // Reduced from 16
                    ),
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary.withOpacity(0.3),
                        theme.colorScheme.secondary.withOpacity(0.3),
                      ],
                    ),
                    image: song.coverUrl != null
                        ? DecorationImage(
                      image: NetworkImage(song.coverUrl!),
                      fit: BoxFit.cover,
                    )
                        : null,
                  ),
                  child: song.coverUrl == null
                      ? Icon(
                    Icons.music_note,
                    size: 30, // Reduced from 40
                    color: theme.colorScheme.primary,
                  )
                      : null,
                ),
                // Favorite button
                if (onToggleFavorite != null)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: isFavorite ? Colors.red : Colors.white,
                          size: 14, // Reduced from 16
                        ),
                        onPressed: onToggleFavorite,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 24, // Reduced from 28
                          minHeight: 24, // Reduced from 28
                        ),
                        iconSize: 14, // Added iconSize
                      ),
                    ),
                  ),
              ],
            ),

            // Song info
            Padding(
              padding: const EdgeInsets.all(6), // Reduced from 8
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    style: theme.textTheme.bodySmall?.copyWith( // Changed from bodyMedium
                      fontWeight: FontWeight.bold,
                      fontSize: 12, // Fixed font size
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.artist,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 10, // Fixed font size
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  // Edit/Delete buttons for local songs
                  if (song.isLocal && (onEdit != null || onDelete != null))
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (onEdit != null)
                          IconButton(
                            icon: const Icon(Icons.edit, size: 12), // Reduced from 14
                            onPressed: onEdit,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 20, // Reduced from 24
                              minHeight: 20, // Reduced from 24
                            ),
                            iconSize: 12, // Added iconSize
                          ),
                        if (onDelete != null)
                          IconButton(
                            icon: const Icon(Icons.delete, size: 12, color: Colors.red), // Reduced from 14
                            onPressed: onDelete,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 20, // Reduced from 24
                              minHeight: 20, // Reduced from 24
                            ),
                            iconSize: 12, // Added iconSize
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}