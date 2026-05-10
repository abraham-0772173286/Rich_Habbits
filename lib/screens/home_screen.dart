import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/utils.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_sheet.dart';
import 'all_transactions_screen.dart';
import 'spending_simulator_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.userId, super.key});
  final String userId;

  @override
  Widget build(BuildContext context) {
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
                Text(
                  '$greeting ${name?.split(' ').first ?? ''} 👋',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Your money, sorted.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: const Color(0xFFE1D7BB)),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: kNavyCard,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Total balance',
                        style: TextStyle(
                          color: Color(0x99FFFFFF),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatCurrency(saved),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _balancePill(
                              'Income',
                              formatCurrency(totalIncome),
                              kTealLight,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _balancePill(
                              'Spent',
                              formatCurrency(totalSpent),
                              const Color(0xFFF09595),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _balancePill(
                              'Saved',
                              formatCurrency(saved),
                              const Color(0xFF8EB5FF),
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
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        _quickChip(
                          context: context,
                          icon: Icons.receipt_long_outlined,
                          label: 'Expense',
                          color: const Color(0xFFFBEAF0),
                          iconColor: const Color(0xFF993556),
                          onTap: () => _openAdd(context),
                        ),
                        const SizedBox(width: 8),
                        _quickChip(
                          context: context,
                          icon: Icons.payments_outlined,
                          label: 'Income',
                          color: const Color(0xFFEAF3DE),
                          iconColor: const Color(0xFF3B6D11),
                          onTap: () => _openAdd(context),
                        ),
                        const SizedBox(width: 8),
                        _quickChip(
                          context: context,
                          icon: Icons.bar_chart_outlined,
                          label: 'Coach',
                          color: const Color(0xFFE6F1FB),
                          iconColor: const Color(0xFF185FA5),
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
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Recent transactions',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AllTransactionsScreen(userId: userId),
                        ),
                      ),
                      child: Text('${recentSnapshots.length} items'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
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
                              ).colorScheme.onSurface.withValues(alpha: 0.3),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(color: Color(0x80FFFFFF), fontSize: 10),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickChip({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: <Widget>[
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(height: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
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
