import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../firebase_options.dart';

Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initializeForUser(String userId) async {
    if (!_initialized) {
      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'budget_alerts',
        'Budget alerts',
        description: 'Alerts when budget is almost reached',
        importance: Importance.high,
      );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
          
      await _localNotifications.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
      );

      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        final RemoteNotification? notification = message.notification;
        if (notification == null) return;
        await _localNotifications.show(
          notification.hashCode,
          notification.title,
          notification.body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'budget_alerts',
              'Budget alerts',
              channelDescription: 'Alerts when budget is almost reached',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
        );
      });
      _initialized = true;
    }

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    final String? token = await _messaging.getToken();
    if (token != null) {
      await FirebaseFirestore.instance.collection('users').doc(userId).set(
        <String, dynamic>{
          'fcmTokens': FieldValue.arrayUnion(<String>[token]),
        },
        SetOptions(merge: true),
      );
    }
    _messaging.onTokenRefresh.listen((String t) async {
      await FirebaseFirestore.instance.collection('users').doc(userId).set(
        <String, dynamic>{
          'fcmTokens': FieldValue.arrayUnion(<String>[t]),
        },
        SetOptions(merge: true),
      );
    });
  }
}
