import 'dart:io';
import 'dart:math';
import 'package:audio_pro/screens/notifications/notifications_screen.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
import '../core/theme/app_colors.dart';
import '../core/utils/responsive_helper.dart';
import '../models/song_model.dart';
import '../services/audio_player_service.dart';
import '../services/notification_service.dart';
import 'audio_player_screen.dart';
import '../widgets/song_list_tile.dart';
import '../widgets/featured_song_card.dart';
import '../widgets/quick_access_card.dart';
import '../widgets/category_chip.dart';
import '../widgets/edit_song_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  List<SongModel> uploadedSongs = [];
  List<SongModel> favoriteSongs = [];
  List<SongModel> filteredSongs = [];
  List<SongModel> allSongs = [];

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'All';
  bool _isSearching = false;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final List<String> _categories = [
    'All',
    'Favorites',
    'Recently Added',
    'Pop',
    'Rock',
    'Hip Hop',
    'Electronic',
    'Jazz',
    'Classical',
  ];

  final List<Map<String, dynamic>> _quickAccessItems = [
    {'title': 'Favorites', 'icon': Icons.favorite, 'color': AppColors.error},
    {
      'title': 'Playlists',
      'icon': Icons.playlist_play,
      'color': AppColors.success,
    },
    {'title': 'Downloads', 'icon': Icons.download, 'color': AppColors.info},
    {'title': 'Settings', 'icon': Icons.settings, 'color': AppColors.warning},
  ];

  @override
  void initState() {
    super.initState();
    _loadSavedSongs();
    _loadFavorites();
    _setupSearchListener();
    _setupAnimations();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  void _setupSearchListener() {
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
        _filterSongs();
      });
    });
  }

  void _filterSongs() {
    allSongs = [...uploadedSongs];

    filteredSongs = allSongs.where((song) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          song.title.toLowerCase().contains(_searchQuery) ||
          song.artist.toLowerCase().contains(_searchQuery);

      bool matchesCategory = _selectedCategory == 'All';

      if (_selectedCategory == 'Favorites') {
        matchesCategory = favoriteSongs.any((s) => s.id == song.id);
      } else if (_selectedCategory == 'Recently Added') {
        matchesCategory = true;
      } else if (_selectedCategory != 'All' &&
          _selectedCategory != 'Favorites') {
        matchesCategory = song.genres.contains(_selectedCategory);
      }

      return matchesSearch && matchesCategory;
    }).toList();
  }

  Future<void> _loadSavedSongs() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/songs.json');

      if (await file.exists()) {
        final contents = await file.readAsString();
        final List<dynamic> jsonList = json.decode(contents);
        setState(() {
          uploadedSongs = jsonList
              .map((json) => SongModel.fromJson(json))
              .toList();
          _filterSongs();
        });
      }
    } catch (e) {
      debugPrint('Error loading songs: $e');
    }
  }

  Future<void> _loadFavorites() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/favorites.json');

      if (await file.exists()) {
        final contents = await file.readAsString();
        final List<dynamic> jsonList = json.decode(contents);
        setState(() {
          favoriteSongs = jsonList
              .map((json) => SongModel.fromJson(json))
              .toList();
        });
      }
    } catch (e) {
      debugPrint('Error loading favorites: $e');
    }
  }

  Future<void> _saveSongs() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/songs.json');
      final jsonList = uploadedSongs.map((song) => song.toJson()).toList();
      await file.writeAsString(json.encode(jsonList));
    } catch (e) {
      debugPrint('Error saving songs: $e');
    }
  }

  Future<void> _saveFavorites() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/favorites.json');
      final jsonList = favoriteSongs.map((song) => song.toJson()).toList();
      await file.writeAsString(json.encode(jsonList));
    } catch (e) {
      debugPrint('Error saving favorites: $e');
    }
  }

  Future<void> _uploadAudio() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: true,
      );

      if (result != null) {
        int successCount = 0;

        for (var file in result.files) {
          if (file.path != null) {
            // Extension check manually
            final extension = file.name.split('.').last.toLowerCase();
            final audioExtensions = [
              'mp3',
              'wav',
              'aac',
              'flac',
              'm4a',
              'ogg',
              'opus',
              'mpeg',
              'mp4',
            ];

            if (!audioExtensions.contains(extension)) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${file.name} is not a supported audio file'),
                  backgroundColor: Colors.orange,
                  behavior: SnackBarBehavior.floating,
                ),
              );
              continue;
            }

            // Clean filename for Windows
            String fileName = file.name;
            if (Platform.isWindows) {
              fileName = fileName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
              fileName = fileName.replaceAll(' ', '_');
            }

            final appDir = await getApplicationDocumentsDirectory();
            final localFile = File('${appDir.path}/$fileName');

            // Copy file if it doesn't exist
            if (!await localFile.exists()) {
              await File(file.path!).copy(localFile.path);
            }

            // Verify file was copied
            if (!await localFile.exists()) {
              debugPrint('Failed to copy file: ${file.path}');
              continue;
            }

            final audioDuration = Duration(
              minutes: Random().nextInt(4) + 2,
              seconds: Random().nextInt(59),
            );

            final song = SongModel(
              id:
                  DateTime.now().millisecondsSinceEpoch.toString() +
                  Random().nextInt(1000).toString(),
              title: file.name.split('.').first,
              artist: 'Unknown Artist',
              album: 'Unknown Album',
              coverUrl: null,
              audioUrl: localFile.path,
              duration: audioDuration,
              isLocal: true,
              genres: [],
            );

            setState(() {
              uploadedSongs.add(song);
            });

            successCount++;
          }
        }

        if (successCount > 0) {
          await _saveSongs();
          _filterSongs();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '$successCount audio file(s) uploaded successfully',
              ),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Upload error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error uploading audio: ${e.toString()}'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Future<void> _editSong(BuildContext context, SongModel song) async {
    final result = await showDialog<SongModel>(
      context: context,
      builder: (context) => EditSongDialog(song: song),
    );

    if (result != null) {
      setState(() {
        final index = uploadedSongs.indexWhere((s) => s.id == song.id);
        if (index != -1) {
          uploadedSongs[index] = result;
        }

        final favIndex = favoriteSongs.indexWhere((s) => s.id == song.id);
        if (favIndex != -1) {
          favoriteSongs[favIndex] = result;
        }

        _filterSongs();
      });

      await _saveSongs();
      await _saveFavorites();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Song updated successfully'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteSong(BuildContext context, SongModel song) async {
    // Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Song'),
        content: Text('Are you sure you want to delete "${song.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      try {
        // Remove from uploaded songs list
        setState(() {
          uploadedSongs.removeWhere((s) => s.id == song.id);
          favoriteSongs.removeWhere((s) => s.id == song.id);
          _filterSongs();
        });

        // Save updated lists
        await _saveSongs();
        await _saveFavorites();

        // Delete actual audio file from device
        try {
          final file = File(song.audioUrl);
          if (await file.exists()) {
            await file.delete();
            debugPrint('File deleted: ${song.audioUrl}');
          }
        } catch (e) {
          debugPrint('Error deleting file: $e');
        }

        // Close loading dialog
        Navigator.pop(context);

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${song.title}" deleted successfully'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      } catch (e) {
        // Close loading dialog
        Navigator.pop(context);

        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting song: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  Future<void> _toggleFavorite(SongModel song) async {
    setState(() {
      if (favoriteSongs.any((s) => s.id == song.id)) {
        favoriteSongs.removeWhere((s) => s.id == song.id);
      } else {
        favoriteSongs.add(song);
      }
      _filterSongs();
    });

    await _saveFavorites();
  }

  void _playSong(BuildContext context, List<SongModel> songs, int index) {
    final audioService = context.read<AudioPlayerService>();

    // Windows ke liye special handling
    if (Platform.isWindows) {
      final fixedSongs = songs.map((song) {
        if (song.isLocal) {
          // URI encode mat karo, direct path use karo
          return SongModel(
            id: song.id,
            title: song.title,
            artist: song.artist,
            album: song.album,
            coverUrl: song.coverUrl,
            audioUrl: song.audioUrl, // Direct path use karo
            duration: song.duration,
            genres: song.genres,
            isLocal: song.isLocal,
          );
        }
        return song;
      }).toList();
      audioService.setPlaylist(fixedSongs, initialIndex: index);
    } else {
      audioService.setPlaylist(songs, initialIndex: index);
    }

    audioService.play();

    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AudioPlayerScreen()));
  }

  void _navigateToSettings() {
    Navigator.pushNamed(context, '/settings');
  }

  void _navigateToPlaylists() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Playlists screen coming soon'),
        backgroundColor: AppColors.info,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _navigateToDownloads() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Downloads screen coming soon'),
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
    final screenPadding = ResponsiveHelper.getScreenPadding(context);

    allSongs = [...uploadedSongs];
    if (filteredSongs.isEmpty && _searchQuery.isNotEmpty) {
      _filterSongs();
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      floatingActionButton: isMobile
          ? ScaleTransition(
              scale: _fadeAnimation,
              child: FloatingActionButton.extended(
                onPressed: _uploadAudio,
                icon: const Icon(Icons.upload_file),
                label: const Text('Upload'),
                backgroundColor: AppColors.lightPrimary,
                foregroundColor: Colors.white,
                elevation: 4,
              ),
            )
          : null,
      body: Row(
        children: [
          // Desktop Sidebar
          if (isDesktop) _buildDesktopSidebar(context),

          // Main Content
          Expanded(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // App Bar
                SliverAppBar(
                  floating: true,
                  pinned: true,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  flexibleSpace: FlexibleSpaceBar(
                    titlePadding: EdgeInsets.zero,
                    title: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 32 : 20,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: isDesktop ? 50 : 45,
                            height: isDesktop ? 50 : 45,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.lightPrimary,
                                  AppColors.lightSecondary,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.music_note,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Welcome back,',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: isDark
                                        ? Colors.grey.shade400
                                        : Colors.grey.shade600,
                                    fontSize: ResponsiveHelper.getFontSize(
                                      context,
                                      mobile: 14,
                                      desktop: 15,
                                    ),
                                  ),
                                ),
                                Text(
                                  isDesktop ? 'Audio Player' : 'Audio',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontSize: ResponsiveHelper.getFontSize(
                                      context,
                                      mobile: 20,
                                      desktop: 22,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isDesktop)
                            // Add this import
                            // In the build method, add notification icon with badge
                            Consumer<NotificationService>(
                              builder: (context, notificationService, child) {
                                return Stack(
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(
                                        color: theme.cardColor,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: IconButton(
                                        icon: const Icon(
                                          Icons.notifications_none,
                                        ),
                                        onPressed: () {
                                          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_)=>NotificationsScreen()));
                                        },
                                      ),
                                    ),
                                    if (notificationService.unreadCount > 0)
                                      Positioned(
                                        right: 6,
                                        top: 6,
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            color: Colors.red,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          constraints: const BoxConstraints(
                                            minWidth: 16,
                                            minHeight: 16,
                                          ),
                                          child: Text(
                                            notificationService.unreadCount > 9
                                                ? '9+'
                                                : '${notificationService.unreadCount}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                  actions: isDesktop
                      ? [
                          Container(
                            margin: const EdgeInsets.only(right: 24),
                            decoration: BoxDecoration(
                              color: theme.cardColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: IconButton(
                              icon: const Icon(Icons.notifications_none),
                              onPressed: () {},
                            ),
                          ),
                        ]
                      : null,
                ),

                // Search Bar
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isDesktop ? 32 : 20,
                      vertical: 8,
                    ),
                    child: Container(
                      height: isDesktop ? 50 : 45,
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.grey.shade800
                              : Colors.grey.shade200,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 12),
                          Icon(
                            Icons.search,
                            size: isDesktop ? 22 : 20,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? Colors.grey.shade400
                                : Colors.grey.shade600,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) => _filterSongs(),
                              decoration: InputDecoration(
                                hintText: isDesktop
                                    ? 'Searching...'
                                    : 'Searching...',
                                hintStyle: TextStyle(
                                  fontSize: isDesktop ? 15 : 14,
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.grey.shade500
                                      : Colors.grey.shade400,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                              style: TextStyle(
                                fontSize: isDesktop ? 15 : 14,
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : Colors.grey.shade800,
                              ),
                            ),
                          ),
                          if (_searchController.text.isNotEmpty)
                            IconButton(
                              icon: Icon(
                                Icons.close,
                                size: isDesktop ? 20 : 18,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                _filterSongs();
                              },
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                  ),
                ),

                // Categories
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: isDesktop ? 55 : 50,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 32 : 20,
                      ),
                      itemCount: _categories.length,
                      itemBuilder: (context, index) {
                        final category = _categories[index];
                        final isSelected = _selectedCategory == category;

                        return Container(
                          margin: const EdgeInsets.only(right: 8),
                          child: CategoryChip(
                            label: category,
                            isSelected: isSelected,
                            onTap: () {
                              setState(() {
                                _selectedCategory = category;
                                _filterSongs();
                              });
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // Quick Access Grid
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isDesktop ? 32 : 20,
                      vertical: 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Quick Access',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: ResponsiveHelper.getFontSize(
                              context,
                              mobile: 20,
                              desktop: 22,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount:
                                    ResponsiveHelper.getCrossAxisCount(context),
                                childAspectRatio:
                                    ResponsiveHelper.getCardAspectRatio(
                                      context,
                                    ),
                                crossAxisSpacing:
                                    ResponsiveHelper.getGridSpacing(context),
                                mainAxisSpacing:
                                    ResponsiveHelper.getGridSpacing(context),
                              ),
                          itemCount: _quickAccessItems.length,
                          itemBuilder: (context, index) {
                            final item = _quickAccessItems[index];
                            return QuickAccessCard(
                              title: item['title'],
                              icon: item['icon'],
                              color: item['color'],
                              onTap: () {
                                if (item['title'] == 'Favorites') {
                                  setState(() {
                                    _selectedCategory = 'Favorites';
                                    _filterSongs();
                                  });
                                } else if (item['title'] == 'Settings') {
                                  _navigateToSettings();
                                } else if (item['title'] == 'Playlists') {
                                  _navigateToPlaylists();
                                } else if (item['title'] == 'Downloads') {
                                  _navigateToDownloads();
                                }
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 32 : 20,
                        vertical: 16,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            filteredSongs.isEmpty
                                ? 'All Songs'
                                : 'Search Results',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: ResponsiveHelper.getFontSize(
                                context,
                                mobile: 20,
                                desktop: 22,
                              ),
                            ),
                          ),
                          if (_searchQuery.isNotEmpty)
                            Text(
                              '${filteredSongs.length} found',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.lightPrimary,
                                fontSize: ResponsiveHelper.getFontSize(
                                  context,
                                  mobile: 14,
                                  desktop: 15,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Song List
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 32 : 20,
                  ),
                  sliver: SliverList.builder(
                    itemCount:
                        (filteredSongs.isEmpty
                                ? allSongs.length
                                : filteredSongs.length)
                            .clamp(0, 100),
                    itemBuilder: (context, index) {
                      final songs = filteredSongs.isEmpty
                          ? allSongs
                          : filteredSongs;
                      if (songs.isEmpty) return const SizedBox();

                      final song = songs[index];
                      final isFavorite = favoriteSongs.any(
                        (s) => s.id == song.id,
                      );

                      return FadeTransition(
                        opacity: _fadeAnimation,
                        child: SongListTile(
                          song: song,
                          index: index + 1,
                          isFavorite: isFavorite,
                          onTap: () => _playSong(context, songs, index),
                          onToggleFavorite: () => _toggleFavorite(song),
                          onEdit: uploadedSongs.contains(song)
                              ? () => _editSong(context, song)
                              : null,
                          onDelete: uploadedSongs.contains(song)
                              ? () => _deleteSong(context, song)
                              : null,
                        ),
                      );
                    },
                  ),
                ),

                const SliverPadding(padding: EdgeInsets.only(bottom: 80)),
              ],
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
      width: 260,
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
          // Logo and App Name
          Container(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Column(
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.lightPrimary,
                        AppColors.lightSecondary,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.music_note,
                    color: Colors.white,
                    size: 35,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Music Player',
                  style: theme.textTheme.titleLarge?.copyWith(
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

          // Upload Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: ElevatedButton.icon(
              onPressed: _uploadAudio,
              icon: const Icon(Icons.upload_file),
              label: const Text('Upload Audio'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.lightPrimary,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          const Divider(height: 20),

          // Navigation Menu
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _buildNavItem(Icons.home_rounded, 'Home', true, () {}),
                _buildNavItem(
                  Icons.library_music_rounded,
                  'Library',
                  false,
                  () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Library coming soon')),
                    );
                  },
                ),
                _buildNavItem(Icons.favorite_rounded, 'Favorites', false, () {
                  setState(() {
                    _selectedCategory = 'Favorites';
                    _filterSongs();
                  });
                }),
                _buildNavItem(
                  Icons.playlist_play_rounded,
                  'Playlists',
                  false,
                  _navigateToPlaylists,
                ),
                _buildNavItem(
                  Icons.download_rounded,
                  'Downloads',
                  false,
                  _navigateToDownloads,
                ),
                _buildNavItem(
                  Icons.settings_rounded,
                  'Settings',
                  false,
                  _navigateToSettings,
                ),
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
                        colors: [
                          AppColors.lightPrimary,
                          AppColors.lightSecondary,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.music_note,
                      color: Colors.white,
                      size: 22,
                    ),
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
                            color: isDark
                                ? Colors.grey.shade400
                                : Colors.grey.shade600,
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

  Widget _buildNavItem(
    IconData icon,
    String label,
    bool isSelected,
    VoidCallback onTap,
  ) {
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                        : (isDark
                              ? Colors.grey.shade300
                              : Colors.grey.shade700),
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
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
    final isMobile = ResponsiveHelper.isMobile(context);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AudioPlayerScreen()),
        );
      },
      child: Container(
        height: 70,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.lightPrimary, AppColors.lightSecondary],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          boxShadow: [
            BoxShadow(
              color: theme.primaryColor.withOpacity(0.3),
              blurRadius: 12,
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
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.music_note, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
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
                    Text(
                      song.artist,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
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
                  borderRadius: BorderRadius.circular(10),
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
                      icon: const Icon(
                        Icons.skip_next,
                        color: Colors.white,
                        size: 24,
                      ),
                      onPressed: () {
                        final playlist = audioService.playlist;
                        if (playlist.isNotEmpty) {
                          final nextIndex =
                              (audioService.currentIndex + 1) % playlist.length;
                          audioService.setPlaylist(
                            playlist,
                            initialIndex: nextIndex,
                          );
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
