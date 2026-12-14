import 'dart:io';
import 'package:audio_player/screens/home_screen/widgets/desktop_sidebar.dart';
import 'package:audio_player/screens/home_screen/widgets/home_app_bar.dart';
import 'package:audio_player/screens/home_screen/widgets/home_empty_library_card.dart';
import 'package:audio_player/screens/home_screen/widgets/home_library_banner.dart';
import 'package:audio_player/screens/home_screen/widgets/home_quick_access_grid.dart';
import 'package:audio_player/screens/home_screen/widgets/home_search_bar.dart';
import 'package:audio_player/screens/home_screen/widgets/home_section_header.dart';
import 'package:audio_player/screens/home_screen/widgets/now_playing_bar.dart';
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
import 'audio_player_screen.dart';
import '../widgets/song_list_tile.dart';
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
    final audioService = context.watch<AudioPlayerService>();
    final isDesktop = ResponsiveHelper.isDesktop(context);

    allSongs = [...uploadedSongs];
    if (filteredSongs.isEmpty && _searchQuery.isNotEmpty) {
      _filterSongs();
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Row(
        children: [
          // Desktop Sidebar
          if (isDesktop)
            DesktopSidebar(
              onUploadVideo: _uploadVideoFromGallery,
              onFavoritesTap: () {
                setState(() {
                  _selectedCategory = 'Favorites';
                  _filterSongs();
                });
              },
              onPlaylistsTap: _navigateToPlaylists,
              onDownloadsTap: _navigateToDownloads,
              onSettingsTap: _navigateToSettings,
            ),

          // Main Content
          Expanded(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // App Bar
                HomeAppBar(),

                // Search Bar
                HomeSearchBar(
                  controller: _searchController,
                  onChanged: _filterSongs,
                  onClear: () {
                    _searchController.clear();
                    _filterSongs();
                  },
                ),

                // Library Banner
                HomeLibraryBanner(
                  isImportingAudio: _isImportingAudio,
                  onUploadVideo: _uploadVideoFromGallery,
                  onUploadAudio: _uploadAudio,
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
                HomeQuickAccessGrid(
                  favoritesCount: favoriteSongs.length,
                  downloadsCount: uploadedSongs
                      .where((song) => song.isDownloaded)
                      .length,
                  onFavoritesTap: () {
                    setState(() {
                      _selectedCategory = 'Favorites';
                      _filterSongs();
                    });
                  },
                  onPlaylistsTap: _navigateToPlaylists,
                  onDownloadsTap: _navigateToDownloads,
                  onSettingsTap: _navigateToSettings,
                ),

                // Section Header
                HomeSectionHeader(
                  title: _searchQuery.isNotEmpty
                      ? 'Search Results'
                      : _selectedCategory == 'All'
                      ? 'Your songs'
                      : _selectedCategory,
                  isSearching: _searchQuery.isNotEmpty,
                  resultCount: filteredSongs.length,
                  isImportingAudio: _isImportingAudio,
                  onImportTap: _uploadAudio,
                ),

                if (filteredSongs.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 32 : 20,
                      ),
                      child: HomeEmptyLibraryCard(
                        isSearching: _searchQuery.isNotEmpty,
                        onChooseVideo: _uploadVideoFromGallery,
                        onClearSearch: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                            _filterSongs();
                          });
                        },
                      ),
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
          ? NowPlayingBar(song: audioService.currentSong!)
          : null,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _animationController.dispose();
    super.dispose();
  }
}
