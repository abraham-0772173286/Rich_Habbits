import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class AlertService {
  AlertService._();
  static final AlertService instance = AlertService._();

  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    await _localNotifications.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
    );
  }

  Future<void> checkBudgetAlerts(String userId, String category, double amountJustAdded) async {
    final firestore = FirebaseFirestore.instance;

    final budgetSnap = await firestore
        .collection('users')
        .doc(userId)
        .collection('budgetLimits')
        .doc(category)
        .get();

    final limit = (budgetSnap.data()?['limit'] ?? 0.0).toDouble();
    if (limit <= 0) return;

    final now = DateTime.now();
    final firstDayOfMonth = DateTime(now.year, now.month, 1);
    
    final txSnap = await firestore
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .where('type', isEqualTo: 'expense')
        .where('category', isEqualTo: category)
        .where('dateTime', isGreaterThanOrEqualTo: Timestamp.fromDate(firstDayOfMonth))
        .get();

    double totalSpent = 0;
    for (var doc in txSnap.docs) {
      totalSpent += (doc.data()['amount'] ?? 0.0).toDouble();
    }

    final ratio = totalSpent / limit;
    if (ratio >= 0.8) {
      final percentage = (ratio * 100).round();
      final isExceeded = ratio >= 1.0;
      
      final title = isExceeded ? '🚨 Budget Exceeded!' : '⚠️ Budget Warning';
      final body = isExceeded 
          ? 'You spent more than your $category limit!' 
          : 'You have used $percentage% of your $category budget.';

      await firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .add({
        'title': title,
        'body': body,
        'type': isExceeded ? 'danger' : 'warn',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _localNotifications.show(
        category.hashCode,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'budget_alerts',
            'Budget Alerts',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    }
  }
}
