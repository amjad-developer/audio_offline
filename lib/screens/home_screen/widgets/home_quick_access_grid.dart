import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';

class HomeQuickAccessGrid extends StatelessWidget {
  final int favoritesCount;
  final int downloadsCount;
  final VoidCallback onFavoritesTap;
  final VoidCallback onPlaylistsTap;
  final VoidCallback onDownloadsTap;
  final VoidCallback onSettingsTap;

  const HomeQuickAccessGrid({
    super.key,
    required this.favoritesCount,
    required this.downloadsCount,
    required this.onFavoritesTap,
    required this.onPlaylistsTap,
    required this.onDownloadsTap,
    required this.onSettingsTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);

    final items = <Map<String, dynamic>>[
      {'title': 'Favorites', 'icon': Icons.favorite_outline, 'color': AppColors.error, 'count': favoritesCount, 'onTap': onFavoritesTap},
      {'title': 'Playlists', 'icon': Icons.queue_music_outlined, 'color': AppColors.success, 'count': null, 'onTap': onPlaylistsTap},
      {'title': 'Downloads', 'icon': Icons.download_outlined, 'color': AppColors.info, 'count': downloadsCount, 'onTap': onDownloadsTap},
      {'title': 'Settings', 'icon': Icons.settings_outlined, 'color': AppColors.warning, 'count': null, 'onTap': onSettingsTap},
    ];

    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isDesktop ? 32 : 20,
          vertical: 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Your collection',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: ResponsiveHelper.getFontSize(
                  context,
                  mobile: 20,
                  desktop: 22,
                ),
              ),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              primary: false,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                  SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount:
                        ResponsiveHelper.getCrossAxisCount(context),
                    mainAxisExtent: 58,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return _QuickAccessCard(
                  title: item['title'],
                  icon: item['icon'],
                  color: item['color'],
                  count: item['count'],
                  onTap: item['onTap'],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAccessCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final int? count;
  final VoidCallback onTap;

  const _QuickAccessCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(icon, color: color, size: 14),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (count != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        '$count songs',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 9,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}