import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart' as ja;

import '../models/song_model.dart';

class AudioPlayerService extends ChangeNotifier {
  final ja.AudioPlayer _audioPlayer = ja.AudioPlayer();
  List<SongModel> _playlist = [];
  List<SongModel> _originalPlaylist = [];
  int _currentIndex = 0;
  bool _isPlaying = false;
  bool _isShuffled = false;
  bool _autoPlayNext = true;
  String? _playbackError;
  late final Future<void> _preferencesReady;
  RepeatMode _repeatMode = RepeatMode.off;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  Future<void> _playlistLoad = Future<void>.value();

  final ValueNotifier<Duration> positionNotifier = ValueNotifier(Duration.zero);
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;
  StreamSubscription<ja.PlayerState>? _playerStateSubscription;
  StreamSubscription<int?>? _indexSubscription;

  List<SongModel> get playlist => _playlist;
  SongModel? get currentSong =>
      _playlist.isNotEmpty && _currentIndex < _playlist.length
      ? _playlist[_currentIndex]
      : null;
  bool get autoPlayNext => _autoPlayNext;
  String? get playbackError => _playbackError;
  bool get isPlaying => _isPlaying;
  bool get isShuffled => _isShuffled;
  RepeatMode get repeatMode => _repeatMode;
  Duration get currentPosition => _currentPosition;
  Duration get totalDuration => _totalDuration;
  int get currentIndex => _currentIndex;

  AudioPlayerService() {
    _preferencesReady = _loadPreferences();
    _positionSubscription = _audioPlayer
        .createPositionStream(
          minPeriod: const Duration(milliseconds: 16),
          maxPeriod: const Duration(milliseconds: 33),
        )
        .listen((position) {
          _currentPosition = position;
          positionNotifier.value = position;
        });
    _durationSubscription = _audioPlayer.durationStream.listen((duration) {
      _totalDuration = duration ?? Duration.zero;
      notifyListeners();
    });
    _playerStateSubscription = _audioPlayer.playerStateStream.listen((state) {
      final completed = state.processingState == ja.ProcessingState.completed;
      _isPlaying = state.playing && !completed;
      // Native playlist playback advances between songs automatically.
      if (completed && state.playing) unawaited(_audioPlayer.pause());
      notifyListeners();
    });
    _indexSubscription = _audioPlayer.currentIndexStream.listen((index) {
      if (_autoPlayNext && index != null && index < _playlist.length) {
        _currentIndex = index;
        _currentPosition = Duration.zero;
        positionNotifier.value = Duration.zero;
        notifyListeners();
      }
    });
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _autoPlayNext = prefs.getBool('autoPlayNext') ?? true;
    notifyListeners();
  }

  Future<void> setAutoPlayNext(bool enabled) async {
    await _preferencesReady;
    if (_autoPlayNext == enabled) return;
    await _playlistLoad;
    final position = _audioPlayer.position;
    final wasPlaying = _isPlaying;
    await _audioPlayer.pause();
    _autoPlayNext = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('autoPlayNext', enabled);
    try {
      _playlistLoad = _loadPlaylist(initialPosition: position);
      await _playlistLoad;
      if (wasPlaying) await play();
    } catch (error) {
      _reportPlaybackError(error);
    }
  }

  void _reportPlaybackError(Object error) {
    debugPrint('Playback failed: $error');
    _playbackError = 'Could not play this file. Please import the video again.';
    _isPlaying = false;
    notifyListeners();
  }

  Future<ja.AudioSource> _sourceForSong(SongModel song) async {
    final parsedUri = Uri.tryParse(song.audioUrl);
    var uri =
        parsedUri != null &&
            (parsedUri.scheme == 'http' || parsedUri.scheme == 'https')
        ? parsedUri
        : Uri.file(song.audioUrl);
    // iOS can move the app's Documents directory when installing an update.
    if (uri.scheme == 'file' && !await File.fromUri(uri).exists()) {
      final marker = song.audioUrl.lastIndexOf('/Documents/');
      if (marker >= 0) {
        final documents = await getApplicationDocumentsDirectory();
        final relativePath = song.audioUrl.substring(
          marker + '/Documents/'.length,
        );
        uri = Uri.file('${documents.path}/$relativePath');
      }
    }
    return ja.AudioSource.uri(
      uri,
      tag: MediaItem(
        id: song.id,
        title: song.title,
        artist: song.artist,
        album: song.album,
        duration: song.duration > Duration.zero ? song.duration : null,
        artUri: song.coverUrl == null ? null : Uri.tryParse(song.coverUrl!),
      ),
    );
  }

  Future<Duration?> getAudioDuration(String audioPath) async =>
      currentSong?.audioUrl == audioPath ? _audioPlayer.duration : null;

  void setPlaylist(List<SongModel> songs, {int initialIndex = 0}) {
    _playbackError = null;
    _originalPlaylist = List<SongModel>.from(songs);
    _playlist = List<SongModel>.from(songs);
    _currentIndex = songs.isEmpty ? 0 : initialIndex.clamp(0, songs.length - 1);
    _currentPosition = Duration.zero;
    positionNotifier.value = Duration.zero;
    _totalDuration = Duration.zero;
    _playlistLoad = _loadPlaylist();
    unawaited(_playlistLoad.catchError(_reportPlaybackError));
    notifyListeners();
  }

  Future<void> _loadPlaylist({Duration initialPosition = Duration.zero}) async {
    await _preferencesReady;
    if (_playlist.isEmpty) {
      await _audioPlayer.stop();
      await _audioPlayer.clearAudioSources();
      return;
    }
    await _audioPlayer.setAudioSources(
      await Future.wait(
        (_autoPlayNext ? _playlist : [_playlist[_currentIndex]]).map(
          _sourceForSong,
        ),
      ),
      initialIndex: _autoPlayNext ? _currentIndex : 0,
      initialPosition: initialPosition,
    );
    await _audioPlayer.setLoopMode(_toLoopMode(_repeatMode));
  }

  ja.LoopMode _toLoopMode(RepeatMode mode) => switch (mode) {
    RepeatMode.off => ja.LoopMode.off,
    RepeatMode.all => ja.LoopMode.all,
    RepeatMode.one => ja.LoopMode.one,
  };

  Future<void> addToPlaylist(SongModel song) async {
    _originalPlaylist.add(song);
    if (!_isShuffled) _playlist.add(song);
    _playlistLoad = _loadPlaylist();
    await _playlistLoad;
    notifyListeners();
  }

  Future<void> removeFromPlaylist(String songId) async {
    final currentId = currentSong?.id;
    _originalPlaylist.removeWhere((song) => song.id == songId);
    _playlist.removeWhere((song) => song.id == songId);
    if (_playlist.isEmpty) {
      await stop();
      return;
    }
    _currentIndex = _playlist.indexWhere((song) => song.id == currentId);
    if (_currentIndex < 0) _currentIndex = 0;
    _playlistLoad = _loadPlaylist();
    await _playlistLoad;
    notifyListeners();
  }

  Future<void> play() async {
    try {
      if (_playlist.isEmpty) return;
      await _playlistLoad;
      _playbackError = null;
      if (_audioPlayer.processingState == ja.ProcessingState.completed) {
        await _audioPlayer.seek(
          Duration.zero,
          index: _autoPlayNext ? _currentIndex : 0,
        );
      }
      unawaited(_audioPlayer.play().catchError(_reportPlaybackError));
      _isPlaying = true;
      notifyListeners();
    } catch (error) {
      _reportPlaybackError(error);
    }
  }

  Future<void> pause() async {
    try {
      await _audioPlayer.pause();
      _isPlaying = false;
      notifyListeners();
    } catch (error) {
      debugPrint('Error pausing: $error');
    }
  }

  Future<void> playPause() => _isPlaying ? pause() : play();

  Future<void> stop() async {
    await _audioPlayer.stop();
    _isPlaying = false;
    _currentPosition = Duration.zero;
    positionNotifier.value = Duration.zero;
    notifyListeners();
  }

  Future<void> closePlayer() async {
    // Let any pending source load finish before clearing the native queue.
    try {
      await _playlistLoad;
    } catch (_) {
      // A failed file must still be dismissible.
    }
    await _audioPlayer.stop();
    await _audioPlayer.clearAudioSources();
    _playlist = [];
    _originalPlaylist = [];
    _currentIndex = 0;
    _isPlaying = false;
    _currentPosition = Duration.zero;
    positionNotifier.value = Duration.zero;
    _totalDuration = Duration.zero;
    _playbackError = null;
    notifyListeners();
  }

  Future<void> seek(Duration position) async {
    final target = Duration(
      milliseconds: position.inMilliseconds.clamp(
        0,
        _totalDuration.inMilliseconds,
      ),
    );
    try {
      await _audioPlayer.seek(target);
      _currentPosition = target;
      positionNotifier.value = target;
    } catch (error) {
      _reportPlaybackError(error);
    }
  }

  void playNext() {
    if (_playlist.isEmpty) return;
    final nextIndex = _currentIndex + 1;
    if (nextIndex >= _playlist.length && _repeatMode != RepeatMode.all) {
      unawaited(
        _audioPlayer.seek(
          Duration.zero,
          index: _autoPlayNext ? _currentIndex : 0,
        ),
      );
      return;
    }
    unawaited(playAtIndex(nextIndex % _playlist.length));
  }

  void playPrevious() {
    if (_playlist.isEmpty) return;
    if (_currentPosition > const Duration(seconds: 3)) {
      unawaited(_audioPlayer.seek(Duration.zero));
      return;
    }
    final previousIndex = _currentIndex - 1;
    if (previousIndex < 0 && _repeatMode != RepeatMode.all) {
      unawaited(_audioPlayer.seek(Duration.zero));
      return;
    }
    unawaited(
      playAtIndex((previousIndex + _playlist.length) % _playlist.length),
    );
  }

  Future<void> playAtIndex(int index) async {
    if (index < 0 || index >= _playlist.length) return;
    try {
      await _playlistLoad;
      if (_autoPlayNext) {
        await _audioPlayer.seek(Duration.zero, index: index);
      } else {
        _currentIndex = index;
        _playlistLoad = _loadPlaylist();
        await _playlistLoad;
      }
      await play();
      notifyListeners();
    } catch (error) {
      _reportPlaybackError(error);
    }
  }

  void toggleShuffle() {
    final songId = currentSong?.id;
    _isShuffled = !_isShuffled;
    if (_isShuffled) {
      final current = currentSong;
      final remaining = _playlist.where((song) => song.id != songId).toList()
        ..shuffle();
      _playlist = current == null ? remaining : [current, ...remaining];
      _currentIndex = 0;
    } else {
      _playlist = List<SongModel>.from(_originalPlaylist);
      _currentIndex = _playlist.indexWhere((song) => song.id == songId);
      if (_currentIndex < 0) _currentIndex = 0;
    }
    _playlistLoad = _loadPlaylist();
    notifyListeners();
  }

  void toggleRepeatMode() {
    _repeatMode = switch (_repeatMode) {
      RepeatMode.off => RepeatMode.all,
      RepeatMode.all => RepeatMode.one,
      RepeatMode.one => RepeatMode.off,
    };
    unawaited(_audioPlayer.setLoopMode(_toLoopMode(_repeatMode)));
    notifyListeners();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _indexSubscription?.cancel();
    unawaited(_audioPlayer.dispose());
    positionNotifier.dispose();
    super.dispose();
  }
}

enum RepeatMode { off, all, one }
