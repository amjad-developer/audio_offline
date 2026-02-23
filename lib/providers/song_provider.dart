import 'package:flutter/material.dart';
import '../models/song_model.dart';

class SongProvider extends ChangeNotifier {
  List<SongModel> _uploadedSongs = [];

  List<SongModel> get uploadedSongs => _uploadedSongs;

  void addSongs(List<SongModel> songs) {
    _uploadedSongs.addAll(songs);
    notifyListeners();
  }

  void removeSong(String songId) {
    _uploadedSongs.removeWhere((song) => song.id == songId);
    notifyListeners();
  }

  void updateSong(SongModel updatedSong) {
    final index = _uploadedSongs.indexWhere((song) => song.id == updatedSong.id);
    if (index != -1) {
      _uploadedSongs[index] = updatedSong;
      notifyListeners();
    }
  }

  void setSongs(List<SongModel> songs) {
    _uploadedSongs = songs;
    notifyListeners();
  }
}