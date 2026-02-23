import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import '../models/song_model.dart';

class AudioPlayerService extends ChangeNotifier {
  final AudioPlayer _audioPlayer = AudioPlayer();
  List<SongModel> _playlist = [];
  List<SongModel> _originalPlaylist = [];
  int _currentIndex = 0;
  bool _isPlaying = false;
  bool _isShuffled = false;
  RepeatMode _repeatMode = RepeatMode.off;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;

  // Add debounce timer to prevent too many updates
  Timer? _debounceTimer;

  StreamSubscription? _positionSubscription;
  StreamSubscription? _durationSubscription;
  StreamSubscription? _playerStateSubscription;
  StreamSubscription? _playerCompleteSubscription;

  // Getters
  List<SongModel> get playlist => _playlist;
  SongModel? get currentSong => _playlist.isNotEmpty ? _playlist[_currentIndex] : null;
  bool get isPlaying => _isPlaying;
  bool get isShuffled => _isShuffled;
  RepeatMode get repeatMode => _repeatMode;
  Duration get currentPosition => _currentPosition;
  Duration get totalDuration => _totalDuration;
  int get currentIndex => _currentIndex;

  AudioPlayerService() {
    _initAudioPlayer();
  }

  void _initAudioPlayer() {
    _positionSubscription = _audioPlayer.onPositionChanged.listen((position) {
      _currentPosition = position;
      // Debounce to avoid too many rebuilds
      _debounceTimer?.cancel();
      _debounceTimer = Timer(const Duration(milliseconds: 100), () {
        notifyListeners();
      });
    });

    _durationSubscription = _audioPlayer.onDurationChanged.listen((duration) {
      _totalDuration = duration;
      notifyListeners();
    });

    _playerStateSubscription = _audioPlayer.onPlayerStateChanged.listen((state) {
      _isPlaying = state == PlayerState.playing;
      notifyListeners();
    });

    _playerCompleteSubscription = _audioPlayer.onPlayerComplete.listen((event) {
      _playNext();
    });
  }

  // Windows ke liye URL handling
  String getWindowsAudioUrl(String audioUrl) {
    try {
      final file = File(audioUrl);
      if (!file.existsSync()) {
        debugPrint('File does not exist: $audioUrl');

        // Try with different path formats
        final decodedPath = Uri.decodeFull(audioUrl);
        final decodedFile = File(decodedPath);
        if (decodedFile.existsSync()) {
          return decodedFile.path;
        }
        return audioUrl;
      }
      return file.path;
    } catch (e) {
      debugPrint('Error in getWindowsAudioUrl: $e');
      return audioUrl;
    }
  }

  // Android ke liye URL handling
  String getAndroidAudioUrl(String audioUrl) {
    try {
      final file = File(audioUrl);

      // Check if file exists
      if (file.existsSync()) {
        return file.path;
      }

      // Try with different path formats
      debugPrint('File not found at: $audioUrl');

      // Try to get file from content URI if it's from external storage
      if (audioUrl.startsWith('file://')) {
        final path = audioUrl.replaceFirst('file://', '');
        final altFile = File(path);
        if (altFile.existsSync()) {
          return altFile.path;
        }
      }

      return audioUrl;
    } catch (e) {
      debugPrint('Error in getAndroidAudioUrl: $e');
      return audioUrl;
    }
  }

  Future<void> _loadSong(SongModel song) async {
    try {
      await _audioPlayer.stop();

      String audioUrl;

      if (Platform.isWindows) {
        audioUrl = getWindowsAudioUrl(song.audioUrl);
        debugPrint('Loading Windows audio from: $audioUrl');

        final file = File(audioUrl);
        if (!await file.exists()) {
          debugPrint('File not found at: $audioUrl');
          return;
        }
      } else if (Platform.isAndroid) {
        audioUrl = getAndroidAudioUrl(song.audioUrl);
        debugPrint('Loading Android audio from: $audioUrl');

        final file = File(audioUrl);
        if (!await file.exists()) {
          debugPrint('File not found at: $audioUrl');
          return;
        }
      } else {
        audioUrl = song.audioUrl;
      }

      final source = UrlSource(audioUrl);
      await _audioPlayer.setSource(source);
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading song: $e');
    }
  }

  // Get audio duration method
  Future<Duration?> getAudioDuration(String path) async {
    try {
      final player = AudioPlayer();

      String audioUrl = path;
      if (Platform.isWindows) {
        audioUrl = getWindowsAudioUrl(path);
      } else if (Platform.isAndroid) {
        audioUrl = getAndroidAudioUrl(path);
      }

      final source = UrlSource(audioUrl);
      await player.setSource(source);

      Completer<Duration?> completer = Completer();
      StreamSubscription? sub;

      sub = player.onDurationChanged.listen((duration) {
        if (!completer.isCompleted) {
          completer.complete(duration);
          sub?.cancel();
        }
      });

      // Timeout agar duration nahi milta
      Future.delayed(const Duration(seconds: 3), () {
        if (!completer.isCompleted) {
          completer.complete(null);
          sub?.cancel();
        }
      });

      final duration = await completer.future;
      await player.dispose();

      return duration;
    } catch (e) {
      debugPrint('Error getting audio duration: $e');
      return null;
    }
  }

  void setPlaylist(List<SongModel> songs, {int initialIndex = 0}) {
    _originalPlaylist = List.from(songs);
    _playlist = List.from(songs);
    _currentIndex = initialIndex.clamp(0, _playlist.length - 1);

    if (_playlist.isNotEmpty) {
      _loadSong(_playlist[_currentIndex]);
    }
    notifyListeners();
  }

  Future<void> addToPlaylist(SongModel song) async {
    _originalPlaylist.add(song);
    if (!_isShuffled) {
      _playlist.add(song);
    }
    notifyListeners();
  }

  Future<void> removeFromPlaylist(String songId) async {
    _originalPlaylist.removeWhere((song) => song.id == songId);
    _playlist.removeWhere((song) => song.id == songId);

    if (_playlist.isEmpty) {
      await stop();
    } else if (_currentIndex >= _playlist.length) {
      _currentIndex = _playlist.length - 1;
      _loadSong(_playlist[_currentIndex]);
    }
    notifyListeners();
  }

  Future<void> play() async {
    try {
      if (_playlist.isEmpty) return;

      if (currentSong == null) {
        await _loadSong(_playlist[_currentIndex]);
      }

      await _audioPlayer.resume();
      _isPlaying = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Error playing: $e');
    }
  }

  Future<void> pause() async {
    try {
      await _audioPlayer.pause();
      _isPlaying = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error pausing: $e');
    }
  }

  Future<void> playPause() async {
    if (_isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> stop() async {
    try {
      await _audioPlayer.stop();
      _isPlaying = false;
      _currentPosition = Duration.zero;
      notifyListeners();
    } catch (e) {
      debugPrint('Error stopping: $e');
    }
  }

  Future<void> seek(Duration position) async {
    try {
      await _audioPlayer.seek(position);
      notifyListeners();
    } catch (e) {
      debugPrint('Error seeking: $e');
    }
  }

  void _playNext() {
    if (_playlist.isEmpty) return;

    if (_repeatMode == RepeatMode.one) {
      _loadSong(_playlist[_currentIndex]);
      play();
    } else {
      int nextIndex = _currentIndex + 1;

      if (nextIndex < _playlist.length) {
        _currentIndex = nextIndex;
      } else if (_repeatMode == RepeatMode.all) {
        _currentIndex = 0;
      } else {
        stop();
        return;
      }

      _loadSong(_playlist[_currentIndex]);
      play();
    }
    notifyListeners();
  }

  void playNext() {
    if (_playlist.isEmpty) return;
    _playNext();
  }

  void playPrevious() {
    if (_playlist.isEmpty) return;

    int prevIndex = _currentIndex - 1;

    if (prevIndex >= 0) {
      _currentIndex = prevIndex;
    } else if (_repeatMode == RepeatMode.all) {
      _currentIndex = _playlist.length - 1;
    } else {
      return;
    }

    _loadSong(_playlist[_currentIndex]);
    play();
    notifyListeners();
  }

  void playAtIndex(int index) {
    if (index >= 0 && index < _playlist.length) {
      _currentIndex = index;
      _loadSong(_playlist[_currentIndex]);
      play();
      notifyListeners();
    }
  }

  void toggleShuffle() {
    _isShuffled = !_isShuffled;

    if (_isShuffled) {
      if (_playlist.isNotEmpty) {
        final currentSong = _playlist[_currentIndex];
        final otherSongs = _playlist.where((s) => s.id != currentSong.id).toList()..shuffle();
        _playlist = [currentSong, ...otherSongs];
        _currentIndex = 0;
      }
    } else {
      _playlist = List.from(_originalPlaylist);
      if (_playlist.isNotEmpty) {
        final currentSong = _originalPlaylist[_currentIndex];
        _currentIndex = _originalPlaylist.indexOf(currentSong);
        if (_currentIndex == -1) _currentIndex = 0;
      }
    }

    notifyListeners();
  }

  void toggleRepeatMode() {
    switch (_repeatMode) {
      case RepeatMode.off:
        _repeatMode = RepeatMode.all;
        break;
      case RepeatMode.all:
        _repeatMode = RepeatMode.one;
        break;
      case RepeatMode.one:
        _repeatMode = RepeatMode.off;
        break;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _playerCompleteSubscription?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}

enum RepeatMode { off, all, one }