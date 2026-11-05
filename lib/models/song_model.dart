import 'package:equatable/equatable.dart';

class SongModel extends Equatable {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String? coverUrl;
  final String audioUrl;
  final Duration duration;
  final List<String> genres;
  final bool isLocal;
  final bool isDownloaded;

  const SongModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    this.coverUrl,
    required this.audioUrl,
    required this.duration,
    this.genres = const [],
    this.isLocal = false,
    this.isDownloaded = false,
  });

  @override
  List<Object?> get props => [
    id,
    title,
    artist,
    album,
    coverUrl,
    audioUrl,
    duration,
    genres,
    isLocal,
    isDownloaded,
  ];

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'artist': artist,
    'album': album,
    'coverUrl': coverUrl,
    'audioUrl': audioUrl,
    'duration': duration.inSeconds,
    'genres': genres,
    'isLocal': isLocal,
    'isDownloaded': isDownloaded,
  };

  factory SongModel.fromJson(Map<String, dynamic> json) => SongModel(
    id: json['id'],
    title: json['title'],
    artist: json['artist'],
    album: json['album'],
    coverUrl: json['coverUrl'],
    audioUrl: json['audioUrl'],
    duration: Duration(seconds: json['duration']),
    genres: List<String>.from(json['genres']),
    isLocal: json['isLocal'] ?? false,
    isDownloaded: json['isDownloaded'] ?? false,
  );
}
