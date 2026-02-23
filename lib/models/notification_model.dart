import 'package:flutter/material.dart';

enum NotificationType {
  songUploaded,
  favoriteAdded,
  playlistCreated,
  newRelease,
  tip,
  system,
  promo
}

class NotificationModel {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  final bool isRead;
  final NotificationType type;
  final String? imageUrl;
  final Map<String, dynamic>? data;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    this.isRead = false,
    required this.type,
    this.imageUrl,
    this.data,
  });

  NotificationModel copyWith({
    String? id,
    String? title,
    String? message,
    DateTime? timestamp,
    bool? isRead,
    NotificationType? type,
    String? imageUrl,
    Map<String, dynamic>? data,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      type: type ?? this.type,
      imageUrl: imageUrl ?? this.imageUrl,
      data: data ?? this.data,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'message': message,
    'timestamp': timestamp.toIso8601String(),
    'isRead': isRead,
    'type': type.index,
    'imageUrl': imageUrl,
    'data': data,
  };

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'],
      title: json['title'],
      message: json['message'],
      timestamp: DateTime.parse(json['timestamp']),
      isRead: json['isRead'] ?? false,
      type: NotificationType.values[json['type']],
      imageUrl: json['imageUrl'],
      data: json['data'],
    );
  }

  IconData get icon {
    switch (type) {
      case NotificationType.songUploaded:
        return Icons.upload_file;
      case NotificationType.favoriteAdded:
        return Icons.favorite;
      case NotificationType.playlistCreated:
        return Icons.playlist_add;
      case NotificationType.newRelease:
        return Icons.new_releases;
      case NotificationType.tip:
        return Icons.lightbulb;
      case NotificationType.system:
        return Icons.settings;
      case NotificationType.promo:
        return Icons.card_giftcard;
    }
  }

  Color get color {
    switch (type) {
      case NotificationType.songUploaded:
        return Colors.blue;
      case NotificationType.favoriteAdded:
        return Colors.red;
      case NotificationType.playlistCreated:
        return Colors.green;
      case NotificationType.newRelease:
        return Colors.purple;
      case NotificationType.tip:
        return Colors.orange;
      case NotificationType.system:
        return Colors.grey;
      case NotificationType.promo:
        return Colors.pink;
    }
  }
}