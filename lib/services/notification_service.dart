import 'dart:developer' as dev;
import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  Future<void> requestPermissions() async {
    try {
      NotificationSettings settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      dev.log('User granted permission: ${settings.authorizationStatus}');
    } catch (e) {
      dev.log('Firebase messaging permissions skipped or failed: $e');
    }
  }

  Future<void> initNotifications() async {
    try {
      // Get the token for FCM
      String? token = await _fcm.getToken();
      dev.log('FCM Token: $token');

      // Listen for foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        dev.log('Foreground Message Received: ${message.notification?.title}');
      });

      // Handle background click action
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        dev.log('FCM Message opened app: ${message.data}');
      });
    } catch (e) {
      dev.log('FCM initialization skipped: $e');
    }
  }

  Future<void> scheduleStudyReminder() async {
    dev.log('Mock: Scheduled daily study reminder at 8:00 PM.');
  }

  Future<void> scheduleRevisionReminder(String setName) async {
    dev.log('Mock: Scheduled revision reminder for set "$setName" in 3 days.');
  }

  Future<void> cancelAllReminders() async {
    dev.log('Mock: Canceled all active reminders.');
  }
}
