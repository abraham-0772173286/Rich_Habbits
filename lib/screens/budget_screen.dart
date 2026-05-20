import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../theme/utils.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({required this.userId, super.key});
  final String userId;

  @override
  Widget build(BuildContext context) {
    final CollectionReference<Map<String, dynamic>> budgetCol =
        FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('budgetLimits');
    final CollectionReference<Map<String, dynamic>> txCol = FirebaseFirestore
        .instance
        .collection('users')
        .doc(userId)
        .collection('transactions');

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: budgetCol.snapshots(),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> budgetSnap,
          ) {
            if (!budgetSnap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final Map<String, double> budgets = <String, double>{};
            for (final QueryDocumentSnapshot<Map<String, dynamic>> d
                in budgetSnap.data!.docs) {
              budgets[d.id] = asDouble(d.data()['limit']);
            }

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: txCol.snapshots(),
              builder:
                  (
                    BuildContext context,
                    AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> txSnap,
                  ) {
                    if (!txSnap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final Map<String, double> spent = <String, double>{};
                    for (final String cat in kCategories) {
                      spent[cat] = 0;
                    }
                    for (final QueryDocumentSnapshot<Map<String, dynamic>> d
                        in txSnap.data!.docs) {
                      final Map<String, dynamic> data = d.data();
                      if (data['type'] != 'expense') continue;
                      final String cat =
                          (data['category'] as String?) ?? 'Other';
                      spent[cat] =
                          (spent[cat] ?? 0) + asDouble(data['amount']);
                    }

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(22, 34, 22, 100),
                      children: <Widget>[
                        Text(
                          'Budget limits',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('MMMM y').format(DateTime.now()),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.5),
                              ),
                        ),
                        const SizedBox(height: 16),
                        for (final String cat in kCategories)
                          _BudgetCard(
                            category: cat,
                            limit: budgets[cat] ?? 0,
                            spent: spent[cat] ?? 0,
                            onSave: (double v) async => budgetCol.doc(cat).set(
                              <String, dynamic>{'limit': v},
                            ),
                          ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 58,
                          child: ElevatedButton.icon(
                            onPressed: () {},
                            icon: const Icon(Icons.add_box_outlined),
                            label: const Text('Add budget limit'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kNavyCard,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
            );
          },
    );
  }
}

class _BudgetCard extends StatefulWidget {
  const _BudgetCard({
    required this.category,
    required this.limit,
    required this.spent,
    required this.onSave,
  });
  final String category;
  final double limit;
  final double spent;
  final ValueChanged<double> onSave;

  @override
  State<_BudgetCard> createState() => _BudgetCardState();
}

class _BudgetCardState extends State<_BudgetCard> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.limit == 0 ? '' : widget.limit.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double ratio = widget.limit <= 0
        ? 0
        : (widget.spent / widget.limit).clamp(0, 1);
    final Color barColor = ratio >= 1
        ? kDanger
        : ratio >= 0.8
        ? kWarning
        : kTeal;
    final Color iconColor =
        kCategoryIconColors[widget.category] ?? const Color(0xFF5F5E5A);

    return InkWell(
      onTap: _editLimit,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                kCategoryAssetIcons.containsKey(widget.category)
                    ? Image.asset(
                        kCategoryAssetIcons[widget.category]!,
                        width: 20,
                        height: 20,
                      )
                    : Text(
                        kCategoryEmojis[widget.category] ?? '💰',
                        style: const TextStyle(fontSize: 18),
                      ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.category,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '${formatShortCurrency(widget.spent)} / ${formatShortCurrency(widget.limit)}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.white70,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                color: barColor,
                backgroundColor: kPanel,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editLimit() async {
    final double? value = await showDialog<double>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text('${widget.category} limit'),
        content: TextField(
          controller: _ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Limit (UGX)'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(
              context,
            ).pop(double.tryParse(_ctrl.text.trim()) ?? 0),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (value != null) widget.onSave(value);
  }
}
