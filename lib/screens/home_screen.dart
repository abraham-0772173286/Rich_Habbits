import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/utils.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_sheet.dart';
import 'all_transactions_screen.dart';
import 'spending_simulator_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.userId, super.key});
  final String userId;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('transactions')
          .orderBy('dateTime', descending: true)
          .snapshots(),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
          ) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final List<Map<String, dynamic>> docs = snapshot.data!.docs
                .map(
                  (QueryDocumentSnapshot<Map<String, dynamic>> d) => d.data(),
                )
                .toList();

            final double totalIncome = docs
                .where((Map<String, dynamic> d) => d['type'] == 'income')
                .fold<double>(0, (double p, d) => p + asDouble(d['amount']));
            final double totalSpent = docs
                .where((Map<String, dynamic> d) => d['type'] == 'expense')
                .fold<double>(0, (double p, d) => p + asDouble(d['amount']));
            final double saved = totalIncome - totalSpent;

            final DateTime now = DateTime.now();
            final double todaySpend = docs
                .where((Map<String, dynamic> d) {
                  if (d['type'] != 'expense') return false;
                  final Timestamp? ts = d['dateTime'] as Timestamp?;
                  if (ts == null) return false;
                  final DateTime dt = ts.toDate();
                  return dt.year == now.year &&
                      dt.month == now.month &&
                      dt.day == now.day;
                })
                .fold<double>(0, (double p, d) => p + asDouble(d['amount']));

            final int daysLeft =
                DateUtils.getDaysInMonth(now.year, now.month) - now.day;
            final List<Map<String, dynamic>> todayExpenses = docs
                .where((Map<String, dynamic> d) {
                  if (d['type'] != 'expense') return false;
                  final Timestamp? ts = d['dateTime'] as Timestamp?;
                  if (ts == null) return false;
                  final DateTime dt = ts.toDate();
                  return dt.year == now.year &&
                      dt.month == now.month &&
                      dt.day == now.day;
                })
                .take(5)
                .toList();

            final List<QueryDocumentSnapshot<Map<String, dynamic>>>
            recentSnapshots = snapshot.data!.docs.take(8).toList();

            final String greeting = _greeting();
            final String? name = FirebaseAuth.instance.currentUser?.displayName;

            return ListView(
              padding: const EdgeInsets.fromLTRB(22, 34, 22, 100),
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$greeting ${name?.split(' ').first ?? ''} 👋',
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: isDark ? kBrightBlue : kDeepBlue,
                              fontWeight: FontWeight.w900,
                              fontSize: 26,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Your money, sorted.',
                            style: Theme.of(
                              context,
                            ).textTheme.bodyLarge?.copyWith(
                              color: isDark ? Colors.white70 : Colors.black54,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => NotificationsScreen(userId: userId))
                      ),
                      icon: Image.asset(
                        'assets/images/icons/notification2.gif',
                        width: 28,
                        height: 28,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: kBlueGradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: kDeepBlue.withOpacity(0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Total balance',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatCurrency(saved),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.0,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _balancePill(
                              'Income',
                              formatCurrency(totalIncome),
                              Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _balancePill(
                              'Spent',
                              formatCurrency(totalSpent),
                              Colors.white.withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Quick actions',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: isDark ? kBrightBlue : kDeepBlue,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        _quickChip(
                          context: context,
                          iconWidget: Image.asset('assets/images/icons/Expenses.png', width: 30, height: 30),
                          label: 'Expense',
                          color: isDark ? kNavyCard : Colors.white,
                          iconColor: isDark ? Colors.white : kDeepBlue,
                          onTap: () => _openAdd(context),
                        ),
                        const SizedBox(width: 8),
                        _quickChip(
                          context: context,
                          iconWidget: Image.asset('assets/images/icons/income3.gif', width: 30, height: 30),
                          label: 'Income',
                          color: isDark ? kNavyCard : Colors.white,
                          iconColor: isDark ? Colors.white : kDeepBlue,
                          onTap: () => _openAdd(context),
                        ),
                        const SizedBox(width: 8),
                        _quickChip(
                          context: context,
                          iconWidget: Image.asset('assets/images/icons/coach1.gif', width: 30, height: 30),
                          label: 'Coach',
                          color: isDark ? kNavyCard : Colors.white,
                          iconColor: isDark ? Colors.white : kDeepBlue,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => SpendingSimulatorScreen(
                                initialDailySpend: todaySpend <= 0
                                    ? 10000
                                    : todaySpend,
                                initialBalanceLeft: saved <= 0 ? 20000 : saved,
                                initialDaysLeft: daysLeft <= 0 ? 1 : daysLeft,
                                todayExpenses: todayExpenses,
                                monthlySpent: totalSpent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Recent activity',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: isDark ? kBrightBlue : kDeepBlue,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AllTransactionsScreen(userId: userId),
                        ),
                      ),
                      child: Text('See all', style: TextStyle(color: kBrightBlue, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                if (recentSnapshots.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: Column(
                          children: <Widget>[
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 40,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withOpacity(0.3),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'No transactions yet.\nTap Add to start.',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  for (final QueryDocumentSnapshot<Map<String, dynamic>> d
                      in recentSnapshots)
                    TransactionTile(
                      userId: userId,
                      transactionId: d.id,
                      data: d.data(),
                    ),
              ],
            );
          },
    );
  }

  void _openAdd(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTransactionSheet(userId: userId),
    );
  }

  Widget _balancePill(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickChip({
    required BuildContext context,
    required Widget iconWidget,
    required String label,
    required Color color,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: <Widget>[
              iconWidget,
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: iconColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _greeting() {
    final int h = DateTime.now().hour;
    if (h < 12) return 'Good morning,';
    if (h < 17) return 'Good afternoon,';
    return 'Good evening,';
  }
}
