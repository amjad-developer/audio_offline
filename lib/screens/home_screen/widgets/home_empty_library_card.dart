import 'package:flutter/material.dart';

class HomeEmptyLibraryCard extends StatelessWidget {
  final bool isSearching;
  final VoidCallback onChooseVideo;
  final VoidCallback onClearSearch;

  const HomeEmptyLibraryCard({
    super.key,
    required this.isSearching,
    required this.onChooseVideo,
    required this.onClearSearch,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = isSearching ? 'No songs found' : 'Your library is empty';
    final message = isSearching
        ? 'Try another title or artist name.'
        : 'Add videos or audio files to get started.';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isSearching ? Icons.search_off : Icons.music_note_outlined,
              color: theme.colorScheme.primary,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          if (isSearching)
            OutlinedButton(
              onPressed: onClearSearch,
              child: const Text('Clear search'),
            )
          else
            FilledButton.icon(
              onPressed: onChooseVideo,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add your first song'),
            ),
        ],
      ),
    );
  }
}