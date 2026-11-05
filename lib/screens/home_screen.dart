import 'dart:io';
import 'package:audio_pro/screens/notifications/notifications_screen.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_picker/image_picker.dart';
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
  final Set<String> _downloadingSongIds = {};
  final ImagePicker _imagePicker = ImagePicker();
  bool _isImportingVideo = false;
  bool _isImportingAudio = false;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final List<String> _categories = [
    'All',
    'Favorites',
    'Recently Added',
    'Downloads',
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
      } else if (_selectedCategory == 'Downloads') {
        matchesCategory = song.isDownloaded;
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
    if (_isImportingAudio || _isImportingVideo) return;
    setState(() => _isImportingAudio = true);
    const extensions = [
      'mp3',
      'wav',
      'aac',
      'flac',
      'm4a',
      'aiff',
      'aif',
      'ogg',
      'opus',
      'mpeg',
      'mp4',
    ];
    try {
      // FileType.audio opens the Music library on iOS. Use the document
      // picker for audio files stored on the device or in iCloud Drive.
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: extensions,
      );
      if (result.isEmpty || !mounted) return;
      final documents = await getApplicationDocumentsDirectory();
      final directory = Directory('${documents.path}/Audio');
      await directory.create(recursive: true);
      final imported = <SongModel>[];
      int failed = 0;
      for (final file in result) {
        File? destination;
        try {
          final extension = file.name.split('.').last.toLowerCase();
          if (file.path == null || !extensions.contains(extension)) {
            failed++;
            continue;
          }
          final id =
              '${DateTime.now().microsecondsSinceEpoch}_${imported.length}';
          destination = File('${directory.path}/$id.$extension');
          await File(file.path!).copy(destination.path);
          if (await destination.length() == 0) {
            throw const FileSystemException('The selected file is empty');
          }
          imported.add(
            SongModel(
              id: id,
              title: file.name.replaceFirst(RegExp(r'\.[^.]+$'), ''),
              artist: 'Unknown Artist',
              album: 'Imported audio',
              audioUrl: destination.path,
              duration: Duration.zero,
              isLocal: true,
            ),
          );
        } catch (error) {
          failed++;
          debugPrint('Audio import failed: $error');
          try {
            if (destination != null && await destination.exists()) {
              await destination.delete();
            }
          } catch (error) {
            debugPrint('Could not clean incomplete import: $error');
          }
        }
      }
      if (!mounted) return;
      if (imported.isNotEmpty) {
        setState(() {
          uploadedSongs.insertAll(0, imported);
          _filterSongs();
        });
        await _saveSongs();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            imported.isEmpty
                ? 'No audio was imported. Please choose a downloaded audio file.'
                : '${imported.length} audio file(s) added${failed > 0 ? '. $failed file(s) could not be imported.' : '.'}',
          ),
        ),
      );
    } catch (error) {
      debugPrint('Audio picker failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not open or read the selected files. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isImportingAudio = false);
    }
  }

  Future<void> _uploadVideoFromGallery() async {
    if (_isImportingVideo || _isImportingAudio) return;
    _isImportingVideo = true;
    File? copiedVideo;
    bool addedToLibrary = false;
    try {
      final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
      if (video == null || !mounted) return;

      final source = File(video.path);
      if (!await source.exists()) {
        throw const FileSystemException('The selected video could not be read');
      }

      final documents = await getApplicationDocumentsDirectory();
      final mediaDirectory = Directory('${documents.path}/Videos');
      await mediaDirectory.create(recursive: true);

      final originalName = video.name;
      final extension = originalName.contains('.')
          ? originalName.substring(originalName.lastIndexOf('.')).toLowerCase()
          : '.mp4';
      final safeTitle = originalName
          .replaceFirst(RegExp(r'\.[^.]+$'), '')
          .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      copiedVideo = File('${mediaDirectory.path}/${id}_$safeTitle$extension');
      await source.copy(copiedVideo.path);

      if (!mounted) {
        await copiedVideo.delete();
        return;
      }

      final song = SongModel(
        id: id,
        title: safeTitle.replaceAll('_', ' '),
        artist: 'Video audio',
        album: 'Gallery videos',
        audioUrl: copiedVideo.path,
        // The shared background player reads duration when playback starts.
        // Creating a second just_audio player here breaks background playback.
        duration: Duration.zero,
        genres: const [],
        isLocal: true,
      );

      setState(() {
        uploadedSongs.insert(0, song);
        _filterSongs();
      });
      addedToLibrary = true;
      await _saveSongs();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('"${song.title}" added from your video')),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Video import failed: $error\n$stackTrace');
      if (!addedToLibrary && copiedVideo != null) {
        try {
          if (await copiedVideo.exists()) await copiedVideo.delete();
        } catch (cleanupError) {
          debugPrint('Could not remove incomplete video: $cleanupError');
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not import this video. Please try again with a video saved on your device.',
            ),
          ),
        );
      }
    } finally {
      _isImportingVideo = false;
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

  Future<void> _downloadSong(SongModel song) async {
    if (song.isDownloaded || _downloadingSongIds.contains(song.id)) return;

    setState(() => _downloadingSongIds.add(song.id));
    final messenger = ScaffoldMessenger.of(context);
    HttpClient? client;
    File? destinationFile;

    try {
      final documents = await getApplicationDocumentsDirectory();
      final downloadsDirectory = Directory('${documents.path}/Downloads');
      await downloadsDirectory.create(recursive: true);

      final uri = Uri.tryParse(song.audioUrl);
      final sourceIsNetwork =
          uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
      final sourceName = sourceIsNetwork && uri.pathSegments.isNotEmpty
          ? uri.pathSegments.last
          : song.audioUrl.split(RegExp(r'[/\\]')).last;
      final safeName = sourceName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final extension = safeName.contains('.')
          ? safeName.split('.').last
          : 'audio';
      final fileName =
          '${song.id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}.$extension';
      destinationFile = File('${downloadsDirectory.path}/$fileName');

      if (sourceIsNetwork) {
        client = HttpClient();
        final request = await client.getUrl(uri);
        final response = await request.close();
        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw HttpException('Server returned ${response.statusCode}');
        }
        await response.pipe(destinationFile.openWrite());
      } else {
        final sourceFile = File(song.audioUrl);
        if (!await sourceFile.exists()) {
          throw const FileSystemException('Audio file was not found');
        }
        if (sourceFile.absolute.path != destinationFile.absolute.path) {
          await sourceFile.copy(destinationFile.path);
        }
      }

      final downloadedSong = SongModel(
        id: song.id,
        title: song.title,
        artist: song.artist,
        album: song.album,
        coverUrl: song.coverUrl,
        audioUrl: destinationFile.path,
        duration: song.duration,
        genres: song.genres,
        isLocal: true,
        isDownloaded: true,
      );
      final songIndex = uploadedSongs.indexWhere((item) => item.id == song.id);
      if (songIndex >= 0) uploadedSongs[songIndex] = downloadedSong;
      final favoriteIndex = favoriteSongs.indexWhere(
        (item) => item.id == song.id,
      );
      if (favoriteIndex >= 0) favoriteSongs[favoriteIndex] = downloadedSong;
      _filterSongs();
      await _saveSongs();
      await _saveFavorites();

      if (mounted) {
        setState(() {});
        messenger.showSnackBar(
          SnackBar(
            content: Text('"${song.title}" saved for offline listening'),
          ),
        );
      }
    } catch (error) {
      if (destinationFile != null && await destinationFile.exists()) {
        await destinationFile.delete();
      }
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Could not download "${song.title}": $error')),
        );
      }
    } finally {
      client?.close(force: true);
      if (mounted) setState(() => _downloadingSongIds.remove(song.id));
    }
  }

  Future<void> _playSong(
    BuildContext context,
    List<SongModel> songs,
    int index,
  ) async {
    final audioService = context.read<AudioPlayerService>();
    audioService.setPlaylist(songs, initialIndex: index);
    await audioService.play();
    if (!context.mounted) return;
    if (audioService.playbackError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(audioService.playbackError!)));
      return;
    }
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
    setState(() {
      _selectedCategory = 'Downloads';
      _filterSongs();
    });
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
                  pinned: true,
                  toolbarHeight: 80,
                  backgroundColor: theme.scaffoldBackgroundColor,
                  surfaceTintColor: Colors.transparent,
                  titleSpacing: 20,
                  title: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              theme.colorScheme.primary,
                              theme.colorScheme.secondary,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.music_note_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your music, anywhere',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            'Audio Library',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  actions: [
                    Consumer<NotificationService>(
                      builder: (context, notifications, _) => IconButton(
                        tooltip: 'Notifications',
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NotificationsScreen(),
                          ),
                        ),
                        icon: Badge(
                          isLabelVisible: notifications.unreadCount > 0,
                          label: Text('${notifications.unreadCount}'),
                          child: const Icon(Icons.notifications_none_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                ),

                // Search Bar
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isDesktop ? 32 : 20,
                      vertical: 8,
                    ),
                    child: Container(
                      height: 50,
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
                                hintText: 'Search songs or artists',
                                hintStyle: TextStyle(
                                  fontSize: isDesktop ? 15 : 14,
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.grey.shade500
                                      : Colors.grey.shade400,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                filled: false,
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

                SliverToBoxAdapter(
                  child: Container(
                    margin: EdgeInsets.fromLTRB(
                      isDesktop ? 32 : 20,
                      8,
                      isDesktop ? 32 : 20,
                      20,
                    ),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: LinearGradient(
                        colors: [
                          theme.colorScheme.primary.withValues(alpha: 0.18),
                          theme.colorScheme.secondary.withValues(alpha: 0.08),
                        ],
                      ),
                      border: Border.all(
                        color: theme.colorScheme.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Make it your library',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Add videos or audio. Listen wherever you go.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: _isImportingAudio
                                  ? null
                                  : _uploadVideoFromGallery,
                              icon: const Icon(
                                Icons.video_library_outlined,
                                size: 18,
                              ),
                              label: const Text('Add video'),
                              style: FilledButton.styleFrom(
                                backgroundColor: theme.colorScheme.primary,
                                foregroundColor: Colors.white,
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _isImportingAudio
                                  ? null
                                  : _uploadAudio,
                              icon: const Icon(
                                Icons.audio_file_outlined,
                                size: 18,
                              ),
                              label: Text(
                                _isImportingAudio
                                    ? 'Importing…'
                                    : 'Import audio',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Categories
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 38,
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
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Your collection',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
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
                                mainAxisExtent: 78,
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
                              count: item['title'] == 'Favorites'
                                  ? favoriteSongs.length
                                  : item['title'] == 'Downloads'
                                  ? uploadedSongs
                                        .where((song) => song.isDownloaded)
                                        .length
                                  : null,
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
                            _searchQuery.isNotEmpty
                                ? 'Search Results'
                                : _selectedCategory == 'All'
                                ? 'Your songs'
                                : _selectedCategory,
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
                          if (_searchQuery.isEmpty)
                            IconButton(
                              tooltip: 'Import audio from Files',
                              onPressed: _isImportingAudio
                                  ? null
                                  : _uploadAudio,
                              icon: _isImportingAudio
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.library_add_outlined),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (filteredSongs.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 32 : 20,
                      ),
                      child: _buildEmptyLibraryCard(context),
                    ),
                  ),
                // Song List
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 32 : 20,
                  ),
                  sliver: SliverList.builder(
                    itemCount: filteredSongs.length,
                    itemBuilder: (context, index) {
                      final songs = filteredSongs;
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
                          isDownloaded: song.isDownloaded,
                          isDownloading: _downloadingSongIds.contains(song.id),
                          onDownload: song.isDownloaded
                              ? null
                              : () => _downloadSong(song),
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

                const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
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

  Widget _buildEmptyLibraryCard(BuildContext context) {
    final theme = Theme.of(context);
    final noSearchMatches = _searchQuery.isNotEmpty;
    final title = noSearchMatches ? 'No songs found' : 'Your library is empty';
    final message = noSearchMatches
        ? 'Try another title or artist name.'
        : 'Choose a video from your gallery and add its audio here.';

    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 32),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primary.withOpacity(0.16),
            theme.cardColor,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              noSearchMatches ? Icons.search_off : Icons.video_library_outlined,
              color: theme.colorScheme.primary,
              size: 27,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(message, style: theme.textTheme.bodySmall),
                if (!noSearchMatches) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: _uploadVideoFromGallery,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Choose video'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: const Size(0, 38),
                      backgroundColor: theme.colorScheme.primary.withOpacity(
                        0.12,
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _searchController.clear,
                    child: const Text('Clear search'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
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
              onPressed: _uploadVideoFromGallery,
              icon: const Icon(Icons.video_library_outlined),
              label: const Text('Add Video'),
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
          padding: const EdgeInsets.symmetric(horizontal: 12),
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
                      onPressed: audioService.playNext,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Stop and close player',
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                onPressed: audioService.closePlayer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
