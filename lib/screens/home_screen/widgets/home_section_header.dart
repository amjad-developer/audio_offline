import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

class HomeSectionHeader extends StatelessWidget {
  final String title;
  final bool isSearching;
  final int resultCount;
  final bool isImportingAudio;
  final VoidCallback onImportTap;

  const HomeSectionHeader({
    super.key,
    required this.title,
    required this.isSearching,
    required this.resultCount,
    required this.isImportingAudio,
    required this.onImportTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);

    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isDesktop ? 32 : 20,
          vertical: 16,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: ResponsiveHelper.getFontSize(
                          context,
                          mobile: 16,
                          desktop: 18,
                        ),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isSearching) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        '$resultCount',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!isSearching)
              IconButton(
                tooltip: 'Import audio from Files',
                onPressed: isImportingAudio ? null : onImportTap,
                icon: isImportingAudio
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        Icons.add_circle_outline,
                        color: theme.colorScheme.primary,
                        size: 22,
                      ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
          ],
        ),
      ),
    );
  }
}