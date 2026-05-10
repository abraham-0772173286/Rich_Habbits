import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../theme/utils.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({required this.userId, super.key});
  final String userId;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late int _month;

  @override
  void initState() {
    _month = DateTime.now().month;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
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
            final List<Map<String, dynamic>> all = snapshot.data!.docs
                .map(
                  (QueryDocumentSnapshot<Map<String, dynamic>> d) => d.data(),
                )
                .toList();

            final List<Map<String, dynamic>> selected = all.where((
              Map<String, dynamic> t,
            ) {
              final Timestamp? ts = t['dateTime'] as Timestamp?;
              return ts != null && ts.toDate().month == _month;
            }).toList();

            final double income = selected
                .where((Map<String, dynamic> t) => t['type'] == 'income')
                .fold<double>(0, (double p, t) => p + asDouble(t['amount']));
            final double spent = selected
                .where((Map<String, dynamic> t) => t['type'] == 'expense')
                .fold<double>(0, (double p, t) => p + asDouble(t['amount']));

            final Map<String, double> byCategory = <String, double>{};
            for (final Map<String, dynamic> t in selected) {
              if (t['type'] != 'expense') continue;
              final String cat = (t['category'] as String?) ?? 'Other';
              byCategory[cat] = (byCategory[cat] ?? 0) + asDouble(t['amount']);
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: <Widget>[
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 12,
                    separatorBuilder: (BuildContext context, int index) =>
                        const SizedBox(width: 6),
                    itemBuilder: (BuildContext context, int i) {
                      final int month = i + 1;
                      final bool sel = month == _month;
                      return GestureDetector(
                        onTap: () => setState(() => _month = month),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: sel ? kNavyCard : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: sel
                                  ? kNavyCard
                                  : Theme.of(context).colorScheme.outline
                                        .withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            DateFormat('MMM').format(DateTime(2026, month)),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: sel ? Colors.white : null,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _statCard(
                        context: context,
                        label: 'Total income',
                        value: formatCurrency(income),
                        color: kTealLight,
                        bg: const Color(0xFFEAF3DE),
                        icon: Icons.arrow_downward_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _statCard(
                        context: context,
                        label: 'Total spent',
                        value: formatCurrency(spent),
                        color: kDanger,
                        bg: const Color(0xFFFCEBEB),
                        icon: Icons.arrow_upward_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (byCategory.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Column(
                          children: <Widget>[
                            Icon(
                              Icons.pie_chart_outline_rounded,
                              size: 40,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: 8),
                            const Text('No expense data for this month.'),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Spending breakdown',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 220,
                            child: PieChart(
                              PieChartData(
                                sectionsSpace: 3,
                                centerSpaceRadius: 52,
                                sections: byCategory.entries.map((
                                  MapEntry<String, double> e,
                                ) {
                                  final Color color = getCategoryColor(e.key);
                                  return PieChartSectionData(
                                    value: e.value,
                                    color: color,
                                    title: e.key,
                                    radius: 68,
                                    titleStyle: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: byCategory.entries.map((
                              MapEntry<String, double> e,
                            ) {
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: getCategoryColor(e.key),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${e.key} — ${formatCurrency(e.value)}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.labelSmall,
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
    );
  }

  Widget _statCard({
    required BuildContext context,
    required String label,
    required String value,
    required Color color,
    required Color bg,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: color.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
