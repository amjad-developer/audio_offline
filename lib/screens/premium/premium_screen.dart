import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive_helper.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  int _selectedPlan = 1; // 0 for monthly, 1 for yearly
  bool _isDesktopMode = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOut));

    _animationController.forward();
  }

  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _startFreeTrial() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Starting ${_selectedPlan == 0 ? 'Monthly' : 'Yearly'} free trial...'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _restorePurchases() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Restoring purchases...'),
        backgroundColor: AppColors.info,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final audioService = context.watch<AudioPlayerService>();
    final isMobile = ResponsiveHelper.isMobile(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);
    final isTablet = ResponsiveHelper.isTablet(context);

    _isDesktopMode = isDesktop;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          isDesktop ? 'Premium - Desktop Mode' : 'Premium',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(isDesktop ? Icons.arrow_back_ios_new : Icons.close,
              color: theme.primaryColor),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Row(
        children: [
          // Desktop Sidebar
          if (isDesktop) _buildDesktopSidebar(context),

          // Main Content
          Expanded(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: ListView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 40 : 20,
                    vertical: 20,
                  ),
                  children: [
                    // Desktop Header
                    if (isDesktop) _buildDesktopHeader(context),

                    // Time and Song Info Section
                    _buildHeaderSection(context),

                    const SizedBox(height: 20),

                    // Song Count
                    _buildSongCount(context),

                    const SizedBox(height: 30),

                    // Choose Your Plan Text
                    Text(
                      'CHOOSE YOUR PLAN',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                        fontSize: isDesktop ? 18 : 16,
                        color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 20),

                    // Plan Selection Tabs
                    Center(
                      child: Container(
                        width: isDesktop ? 400 : double.infinity,
                        child: _buildPlanTabs(context),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Plan Card - Centered for desktop
                    Center(
                      child: Container(
                        width: isDesktop ? 500 : double.infinity,
                        child: _buildPlanCard(context),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Free Trial Badge
                    _buildFreeTrialBadge(context),

                    const SizedBox(height: 16),

                    // Try For Free Button - Centered for desktop
                    Center(
                      child: Container(
                        width: isDesktop ? 400 : double.infinity,
                        height: 56,
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        child: _buildTryForFreeButton(context),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // No Payment Now Text
                    Center(
                      child: Text(
                        'No Payment Now',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: isDesktop ? 15 : 14,
                          color: isDark ? Colors.grey.shade500 : Colors.grey.shade600,
                        ),
                      ),
                    ),

                    const SizedBox(height: 25),

                    // Terms, Restore, Privacy Row
                    _buildFooterLinks(context),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: !isDesktop && audioService.currentSong != null
          ? _NowPlayingBar(song: audioService.currentSong!)
          : null,
    );
  }

  Widget _buildDesktopSidebar(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final audioService = Provider.of<AudioPlayerService>(context);

    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border(
          right: BorderSide(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // Logo and App Info
          Container(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.lightPrimary, AppColors.lightSecondary],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.star, color: Colors.white, size: 40),
                ),
                const SizedBox(height: 12),
                Text(
                  'Premium',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Desktop Version',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark ? Colors.grey.shade500 : Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 20),

          // Navigation Menu
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _buildDesktopNavItem(Icons.home_rounded, 'Home', false, () {
                  Navigator.pop(context);
                }),
                _buildDesktopNavItem(Icons.star_rounded, 'Premium', true, () {}),
                _buildDesktopNavItem(Icons.favorite_rounded, 'Favorites', false, () {
                  Navigator.pop(context);
                }),
                _buildDesktopNavItem(Icons.settings_rounded, 'Settings', false, () {
                  Navigator.pop(context);
                }),
              ],
            ),
          ),

          // Now Playing in Sidebar
          if (audioService.currentSong != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.lightPrimary, AppColors.lightSecondary],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.music_note, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          audioService.currentSong!.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          audioService.currentSong!.artist,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      audioService.isPlaying ? Icons.pause : Icons.play_arrow,
                      size: 28,
                      color: AppColors.lightPrimary,
                    ),
                    onPressed: () => audioService.playPause(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDesktopNavItem(IconData icon, String label, bool isSelected, VoidCallback onTap) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.lightPrimary.withOpacity(0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: isSelected
                      ? AppColors.lightPrimary
                      : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    color: isSelected
                        ? AppColors.lightPrimary
                        : (isDark ? Colors.grey.shade300 : Colors.grey.shade700),
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopHeader(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Premium Membership',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Unlock all premium features',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const Divider(height: 20),
        ],
      ),
    );
  }

  Widget _buildHeaderSection(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isDesktop = ResponsiveHelper.isDesktop(context);

    return InkWell(
      onTap: () {
        final audioService = context.read<AudioPlayerService>();
        if (audioService.currentSong != null) {
          Navigator.pushNamed(context, '/player');
        }
      },
      borderRadius: BorderRadius.circular(25),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.primaryColor.withOpacity(0.1),
              theme.colorScheme.secondary.withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.access_time,
                color: theme.primaryColor,
                size: isDesktop ? 32 : 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getCurrentTime(),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: isDesktop ? 32 : 28,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Conveniency',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: isDesktop ? 18 : 16,
                    ),
                  ),
                  Text(
                    'Nia Archives',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: isDesktop ? 15 : 14,
                      color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSongCount(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isDesktop = ResponsiveHelper.isDesktop(context);

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: theme.primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: theme.primaryColor.withOpacity(0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.music_note,
              color: theme.primaryColor,
              size: isDesktop ? 24 : 20,
            ),
            const SizedBox(width: 8),
            Text(
              '61',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: isDesktop ? 26 : 22,
                color: theme.primaryColor,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'songs',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: isDesktop ? 16 : 14,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanTabs(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabButton(
              context,
              'Monthly',
              0,
              isDesktop,
            ),
          ),
          Expanded(
            child: _buildTabButton(
              context,
              'Yearly',
              1,
              isDesktop,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(BuildContext context, String text, int index, bool isDesktop) {
    final theme = Theme.of(context);
    final isSelected = _selectedPlan == index;

    return GestureDetector(
      onTap: () => setState(() => _selectedPlan = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
            colors: [AppColors.lightPrimary, AppColors.lightSecondary],
          )
              : null,
          color: isSelected ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              color: isSelected
                  ? Colors.white
                  : theme.primaryColor,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              fontSize: isDesktop ? 16 : 14,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlanCard(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.primaryColor,
            theme.colorScheme.secondary,
          ],
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: theme.primaryColor.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Price
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '\$',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white70,
                  fontSize: isDesktop ? 24 : 20,
                ),
              ),
              Text(
                _selectedPlan == 0 ? '9.99' : '49.99',
                style: theme.textTheme.displaySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: isDesktop ? 54 : 48,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _selectedPlan == 0 ? '/mo' : '/yr',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.white70,
                    fontSize: isDesktop ? 18 : 16,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Features List
          _buildFeatureItem(context, '🎵', 'Unlimited Playlists', isDesktop),
          _buildFeatureItem(context, '📚', 'Exclusive Widgets Themes', isDesktop),
          _buildFeatureItem(context, '🔄', 'Future Updates', isDesktop),
          _buildFeatureItem(context, '📍', 'Ad-Free Experience', isDesktop),

          if (isDesktop) const SizedBox(height: 20),

          if (isDesktop)
            Text(
              'Save ${_selectedPlan == 0 ? '0%' : '40%'} with yearly plan',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem(BuildContext context, String emoji, String text, bool isDesktop) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(
            emoji,
            style: TextStyle(fontSize: isDesktop ? 24 : 20),
          ),
          const SizedBox(width: 12),
          Text(
            text,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w500,
              fontSize: isDesktop ? 18 : 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFreeTrialBadge(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: theme.primaryColor.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          '✨ Free Trial Enabled ✨',
          style: TextStyle(
            color: theme.primaryColor,
            fontWeight: FontWeight.bold,
            fontSize: isDesktop ? 16 : 14,
          ),
        ),
      ),
    );
  }

  Widget _buildTryForFreeButton(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _startFreeTrial,
        borderRadius: BorderRadius.circular(30),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.lightPrimary, AppColors.lightSecondary],
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: theme.primaryColor.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Center(
            child: Text(
              'Try For Free →',
              style: TextStyle(
                color: Colors.white,
                fontSize: isDesktop ? 20 : 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooterLinks(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isDesktop = ResponsiveHelper.isDesktop(context);

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      children: [
        TextButton(
          onPressed: () => _launchURL('https://example.com/terms'),
          child: Text(
            'Terms of Use',
            style: TextStyle(
              color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              fontSize: isDesktop ? 14 : 12,
            ),
          ),
        ),
        Container(
          height: 12,
          width: 1,
          color: isDark ? Colors.grey.shade700 : Colors.grey.shade400,
        ),
        TextButton(
          onPressed: _restorePurchases,
          child: Text(
            'Restore',
            style: TextStyle(
              color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              fontSize: isDesktop ? 14 : 12,
            ),
          ),
        ),
        Container(
          height: 12,
          width: 1,
          color: isDark ? Colors.grey.shade700 : Colors.grey.shade400,
        ),
        TextButton(
          onPressed: () => _launchURL('https://example.com/privacy'),
          child: Text(
            'Privacy Policy',
            style: TextStyle(
              color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              fontSize: isDesktop ? 14 : 12,
            ),
          ),
        ),
      ],
    );
  }

  String _getCurrentTime() {
    final now = DateTime.now();
    return '${now.hour}:${now.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
}

class _NowPlayingBar extends StatelessWidget {
  final SongModel song;

  const _NowPlayingBar({required this.song});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final audioService = context.watch<AudioPlayerService>();

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/player'),
      child: Container(
        height: 70,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.lightPrimary, AppColors.lightSecondary],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: theme.primaryColor.withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.music_note, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      song.artist,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        audioService.isPlaying ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                        size: 24,
                      ),
                      onPressed: () => audioService.playPause(),
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_next, color: Colors.white, size: 24),
                      onPressed: () {
                        final playlist = audioService.playlist;
                        if (playlist.isNotEmpty) {
                          final nextIndex = (audioService.currentIndex + 1) % playlist.length;
                          audioService.setPlaylist(playlist, initialIndex: nextIndex);
                          audioService.play();
                        }
                      },
                    ),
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