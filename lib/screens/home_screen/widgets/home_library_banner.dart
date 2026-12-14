import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

class HomeLibraryBanner extends StatelessWidget {
  final bool isImportingAudio;
  final VoidCallback onUploadVideo;
  final VoidCallback onUploadAudio;

  const HomeLibraryBanner({
    super.key,
    required this.isImportingAudio,
    required this.onUploadVideo,
    required this.onUploadAudio,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);

    return SliverToBoxAdapter(
      child: Container(
        margin: EdgeInsets.fromLTRB(
          isDesktop ? 32 : 20,
          8,
          isDesktop ? 32 : 20,
          16,
        ),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.dividerColor.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  Icons.music_note_rounded,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Make it your library',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Add videos or audio. Listen wherever you go.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isImportingAudio ? null : onUploadVideo,
                    icon: const Icon(Icons.video_library_outlined, size: 16),
                    label: const Text('Add video', style: TextStyle(fontSize: 13)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(color: theme.colorScheme.outline),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isImportingAudio ? null : onUploadAudio,
                    icon: const Icon(Icons.audio_file_outlined, size: 16),
                    label: Text(
                      isImportingAudio ? 'Importing…' : 'Import audio',
                      style: const TextStyle(fontSize: 13),
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}