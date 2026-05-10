import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/utils.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_sheet.dart';

class AllTransactionsScreen extends StatefulWidget {
  const AllTransactionsScreen({required this.userId, super.key});
  final String userId;

  @override
  State<AllTransactionsScreen> createState() => _AllTransactionsScreenState();
}

class _AllTransactionsScreenState extends State<AllTransactionsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _typeFilter = 'all';
  String _categoryFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'All transactions',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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

              final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
                  snapshot.data!.docs.where(_matchesFilters).toList();
              final double income = docs
                  .map(
                    (QueryDocumentSnapshot<Map<String, dynamic>> d) => d.data(),
                  )
                  .where((Map<String, dynamic> d) => d['type'] == 'income')
                  .fold<double>(
                    0,
                    (double total, Map<String, dynamic> d) =>
                        total + asDouble(d['amount']),
                  );
              final double expenses = docs
                  .map(
                    (QueryDocumentSnapshot<Map<String, dynamic>> d) => d.data(),
                  )
                  .where((Map<String, dynamic> d) => d['type'] == 'expense')
                  .fold<double>(
                    0,
                    (double total, Map<String, dynamic> d) =>
                        total + asDouble(d['amount']),
                  );

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: <Widget>[
                  TextField(
                    controller: _searchController,
                    onChanged: (String value) =>
                        setState(() => _query = value.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search place, note, category',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                            ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      filled: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _FilterBar(
                    selectedType: _typeFilter,
                    selectedCategory: _categoryFilter,
                    onTypeChanged: (String value) =>
                        setState(() => _typeFilter = value),
                    onCategoryChanged: (String value) =>
                        setState(() => _categoryFilter = value),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1C1E26) : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Theme.of(
                          context,
                        ).colorScheme.outline.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: _summaryStat(
                            context,
                            'Found',
                            '${docs.length}',
                            kTeal,
                          ),
                        ),
                        Expanded(
                          child: _summaryStat(
                            context,
                            'Income',
                            formatCurrency(income),
                            kTealLight,
                          ),
                        ),
                        Expanded(
                          child: _summaryStat(
                            context,
                            'Spent',
                            formatCurrency(expenses),
                            kDanger,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (docs.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: <Widget>[
                            Icon(
                              Icons.manage_search_rounded,
                              size: 42,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withValues(alpha: 0.35),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'No matching transactions.',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    for (final QueryDocumentSnapshot<Map<String, dynamic>> d
                        in docs)
                      TransactionTile(
                        userId: widget.userId,
                        transactionId: d.id,
                        data: d.data(),
                      ),
                ],
              );
            },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => AddTransactionSheet(userId: widget.userId),
        ),
        backgroundColor: kNavyCard,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_box_outlined),
        label: const Text('Add'),
      ),
    );
  }

  bool _matchesFilters(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> data = doc.data();
    final String type = (data['type'] as String?) ?? '';
    final String category = (data['category'] as String?) ?? 'Other';
    if (_typeFilter != 'all' && type != _typeFilter) return false;
    if (_categoryFilter != 'all' && category != _categoryFilter) return false;
    if (_query.isEmpty) return true;
    final String searchable = <String>[
      data['place'] as String? ?? '',
      data['note'] as String? ?? '',
      category,
      type,
    ].join(' ').toLowerCase();
    return searchable.contains(_query);
  }

  Widget _summaryStat(
    BuildContext context,
    String label,
    String value,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.selectedType,
    required this.selectedCategory,
    required this.onTypeChanged,
    required this.onCategoryChanged,
  });

  final String selectedType;
  final String selectedCategory;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<String> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              _chip(context, 'all', 'All', selectedType, onTypeChanged),
              _chip(
                context,
                'expense',
                'Expenses',
                selectedType,
                onTypeChanged,
              ),
              _chip(context, 'income', 'Income', selectedType, onTypeChanged),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              _chip(
                context,
                'all',
                'All categories',
                selectedCategory,
                onCategoryChanged,
              ),
              for (final String category in kCategories)
                _chip(
                  context,
                  category,
                  category,
                  selectedCategory,
                  onCategoryChanged,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _chip(
    BuildContext context,
    String value,
    String label,
    String selectedValue,
    ValueChanged<String> onChanged,
  ) {
    final bool selected = value == selectedValue;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        label: Text(label),
        onSelected: (_) => onChanged(value),
        selectedColor: kTeal.withValues(alpha: 0.18),
        labelStyle: TextStyle(
          color: selected ? kTeal : Theme.of(context).colorScheme.onSurface,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
        side: BorderSide(
          color: selected
              ? kTeal.withValues(alpha: 0.5)
              : Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
    );
  }
}
