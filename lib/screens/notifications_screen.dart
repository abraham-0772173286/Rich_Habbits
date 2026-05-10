import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({required this.userId, super.key});
  final String userId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const SizedBox.shrink()),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('notifications')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder:
            (
              BuildContext context,
              AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
            ) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
                  snapshot.data!.docs;
              if (docs.isEmpty) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 90),
                  children: <Widget>[
                    Text(
                      'Notifications',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Stay on top of your money',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyLarge?.copyWith(color: const Color(0xFFE1D7BB)),
                    ),
                    const SizedBox(height: 120),
                    Center(
                      child: Column(
                        children: <Widget>[
                          Icon(
                            Icons.notifications_none_outlined,
                            size: 48,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withValues(alpha: 0.3),
                          ),
                          const SizedBox(height: 12),
                          const Text('No notifications yet.'),
                        ],
                      ),
                    ),
                  ],
                );
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 90),
                children: <Widget>[
                  Text(
                    'Notifications',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Stay on top of your money',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: const Color(0xFFE1D7BB)),
                  ),
                  const SizedBox(height: 22),
                  for (int i = 0; i < docs.length; i++) ...<Widget>[
                    Builder(
                      builder: (BuildContext context) {
                        final Map<String, dynamic> data = docs[i].data();
                        final Timestamp? ts = data['createdAt'] as Timestamp?;
                        final String type = (data['type'] as String?) ?? 'info';
                        final Color dotColor = type == 'danger'
                            ? kDanger
                            : type == 'warn'
                            ? kWarning
                            : kTeal;

                        return DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: kLine.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.circle,
                              color: dotColor,
                              size: 12,
                            ),
                            title: Text(
                              data['title'] as String? ?? 'Alert',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            subtitle: Text(
                              '${data['body'] ?? ''} · ${ts == null ? '' : DateFormat('MMM d').format(ts.toDate())}',
                              style: const TextStyle(color: Color(0xFFE1D7BB)),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              );
            },
      ),
    );
  }
}
