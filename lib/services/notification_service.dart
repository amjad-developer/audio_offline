import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../models/notification_model.dart';
import '../models/song_model.dart';

class NotificationService extends ChangeNotifier {
  List<NotificationModel> _notifications = [];
  List<NotificationModel> _unreadNotifications = [];
  int _unreadCount = 0;

  // Getters
  List<NotificationModel> get notifications => _notifications;
  List<NotificationModel> get unreadNotifications => _unreadNotifications;
  int get unreadCount => _unreadCount;

  NotificationService() {
    _loadNotifications();
    _generateSampleNotifications();
  }

  // Load notifications from storage
  Future<void> _loadNotifications() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/notifications.json');

      if (await file.exists()) {
        final contents = await file.readAsString();
        final List<dynamic> jsonList = json.decode(contents);
        _notifications = jsonList.map((json) => NotificationModel.fromJson(json)).toList();
        _sortNotifications();
        _updateUnreadCount();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading notifications: $e');
    }
  }

  // Save notifications to storage
  Future<void> _saveNotifications() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/notifications.json');
      final jsonList = _notifications.map((n) => n.toJson()).toList();
      await file.writeAsString(json.encode(jsonList));
    } catch (e) {
      debugPrint('Error saving notifications: $e');
    }
  }

  // Generate sample notifications
  void _generateSampleNotifications() {
    if (_notifications.isEmpty) {
      _notifications = [
        NotificationModel(
          id: '1',
          title: 'Welcome to Audio Pro!',
          message: 'Thank you for installing Audio Pro. Start uploading your favorite music now.',
          timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
          type: NotificationType.tip,
        ),
        NotificationModel(
          id: '2',
          title: 'Upload Complete',
          message: 'Your song "Midnight Dreams" has been uploaded successfully.',
          timestamp: DateTime.now().subtract(const Duration(hours: 2)),
          type: NotificationType.songUploaded,
        ),
        NotificationModel(
          id: '3',
          title: 'New Feature Available',
          message: 'Try our new equalizer feature for better sound quality.',
          timestamp: DateTime.now().subtract(const Duration(days: 1)),
          type: NotificationType.system,
        ),
        NotificationModel(
          id: '4',
          title: 'Weekly Playlist',
          message: 'Your weekly playlist "Chill Vibes" has been updated with 5 new songs.',
          timestamp: DateTime.now().subtract(const Duration(days: 2)),
          type: NotificationType.playlistCreated,
        ),
        NotificationModel(
          id: '5',
          title: 'Premium Offer',
          message: 'Get 50% off on Premium subscription. Limited time offer!',
          timestamp: DateTime.now().subtract(const Duration(days: 3)),
          type: NotificationType.promo,
          imageUrl: 'https://picsum.photos/200/200?random=5',
        ),
      ];
      _sortNotifications();
      _saveNotifications();
      _updateUnreadCount();
      notifyListeners();
    }
  }

  // Sort notifications by timestamp (newest first)
  void _sortNotifications() {
    _notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  // Update unread count
  void _updateUnreadCount() {
    _unreadNotifications = _notifications.where((n) => !n.isRead).toList();
    _unreadCount = _unreadNotifications.length;
  }

  // Add a new notification
  Future<void> addNotification(NotificationModel notification) async {
    _notifications.insert(0, notification);
    _sortNotifications();
    _updateUnreadCount();
    await _saveNotifications();
    notifyListeners();
  }

  // Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1 && !_notifications[index].isRead) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      _updateUnreadCount();
      await _saveNotifications();
      notifyListeners();
    }
  }

  // Mark all as read
  Future<void> markAllAsRead() async {
    for (int i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    _updateUnreadCount();
    await _saveNotifications();
    notifyListeners();
  }

  // Delete a notification
  Future<void> deleteNotification(String notificationId) async {
    _notifications.removeWhere((n) => n.id == notificationId);
    _updateUnreadCount();
    await _saveNotifications();
    notifyListeners();
  }

  // Clear all notifications
  Future<void> clearAll() async {
    _notifications.clear();
    _updateUnreadCount();
    await _saveNotifications();
    notifyListeners();
  }

  // Generate notification for song upload
  Future<void> notifySongUploaded(SongModel song) async {
    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: 'Upload Complete',
      message: '${song.title} has been uploaded successfully.',
      timestamp: DateTime.now(),
      type: NotificationType.songUploaded,
    );
    await addNotification(notification);
  }

  // Generate notification for favorite added
  Future<void> notifyFavoriteAdded(SongModel song) async {
    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: 'Added to Favorites',
      message: '${song.title} has been added to your favorites.',
      timestamp: DateTime.now(),
      type: NotificationType.favoriteAdded,
    );
    await addNotification(notification);
  }

  // Generate notification for playlist created
  Future<void> notifyPlaylistCreated(String playlistName) async {
    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: 'Playlist Created',
      message: 'Your playlist "$playlistName" has been created.',
      timestamp: DateTime.now(),
      type: NotificationType.playlistCreated,
    );
    await addNotification(notification);
  }
}