import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import '../models/song_model.dart';

class AudioPlayerHandler extends BaseAudioHandler with QueueHandler {
  final List<SongModel> _queue = [];
  int? _currentIndex;

  @override
  Future<void> play() async {
    playbackState.add(playbackState.value.copyWith(
      playing: true,
      processingState: AudioProcessingState.ready,
    ));
  }

  @override
  Future<void> pause() async {
    playbackState.add(playbackState.value.copyWith(
      playing: false,
      processingState: AudioProcessingState.ready,
    ));
  }

  @override
  Future<void> stop() async {
    playbackState.add(playbackState.value.copyWith(
      playing: false,
      processingState: AudioProcessingState.idle,
    ));
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _queue.length) return;
    _currentIndex = index;
    mediaItem.add(_queue[index].toMediaItem());
    playbackState.add(playbackState.value.copyWith(
      playing: true,
      processingState: AudioProcessingState.ready,
    ));
  }

  @override
  Future<void> addQueueItem(MediaItem mediaItem) async {
    // Handle adding to queue
  }

  @override
  Future<void> removeQueueItem(MediaItem mediaItem) async {
    // Handle removing from queue
  }
}

extension SongToMediaItem on SongModel {
  MediaItem toMediaItem() {
    return MediaItem(
      id: id,
      title: title,
      artist: artist,
      album: album,
      duration: duration,
      artUri: coverUrl != null ? Uri.parse(coverUrl!) : null,
    );
  }
}