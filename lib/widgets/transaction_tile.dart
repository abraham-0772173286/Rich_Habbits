import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../theme/utils.dart';
import '../screens/add_transaction_sheet.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    required this.userId,
    required this.transactionId,
    required this.data,
    super.key,
  });

  final String userId;
  final String transactionId;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final String cat = (data['category'] as String?) ?? 'Other';
    final bool isExp = data['type'] == 'expense';
    final Timestamp? ts = data['dateTime'] as Timestamp?;
    final Color iconBg = kCategoryColors[cat] ?? const Color(0xFFF1EFE8);
    final Color iconColor = kCategoryIconColors[cat] ?? const Color(0xFF5F5E5A);

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: kLine.withOpacity(0.7))),
      ),
      child: ListTile(
        onTap: () => _openEditSheet(context),
        contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: kCategoryAssetIcons.containsKey(cat)
                ? Image.asset(
                    kCategoryAssetIcons[cat]!,
                    width: 24,
                    height: 24,
                  )
                : Text(
                    kCategoryEmojis[cat] ?? '💰',
                    style: const TextStyle(fontSize: 18),
                  ),
          ),
        ),
        title: Text(
          data['place'] as String? ?? 'Unknown place',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          '${ts == null ? '' : DateFormat('h:mma • EEE, d MMM').format(ts.toDate())}  ·  $cat',
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withOpacity(0.5),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              '${isExp ? '-' : '+'}${formatCurrency(asDouble(data['amount']))}',
              style: TextStyle(
                color: isExp ? kDanger : kTealLight,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 4),
            PopupMenuButton<_TransactionAction>(
              icon: const Icon(Icons.more_vert, size: 20),
              onSelected: (_TransactionAction action) {
                switch (action) {
                  case _TransactionAction.edit:
                    _openEditSheet(context);
                  case _TransactionAction.delete:
                    _confirmDelete(context);
                }
              },
              itemBuilder: (BuildContext context) =>
                  const <PopupMenuEntry<_TransactionAction>>[
                    PopupMenuItem<_TransactionAction>(
                      value: _TransactionAction.edit,
                      child: ListTile(
                        leading: Icon(Icons.edit_note_outlined),
                        title: Text('Edit'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem<_TransactionAction>(
                      value: _TransactionAction.delete,
                      child: ListTile(
                        leading: Icon(Icons.delete_outline, color: kDanger),
                        title: Text('Delete'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
            ),
          ],
        ),
      ),
    );
  }

  void _openEditSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTransactionSheet(
        userId: userId,
        transactionId: transactionId,
        initialData: data,
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final bool? shouldDelete = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: const Text('This removes it from your balance and stats.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kDanger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !context.mounted) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .doc(transactionId)
        .delete();
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Transaction deleted')));
  }
}

enum _TransactionAction { edit, delete }
