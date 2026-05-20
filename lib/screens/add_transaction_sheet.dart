import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../theme/utils.dart';
import '../services/alert_service.dart';

class AddTransactionSheet extends StatefulWidget {
  const AddTransactionSheet({
    required this.userId,
    this.transactionId,
    this.initialData,
    super.key,
  });

  final String userId;
  final String? transactionId;
  final Map<String, dynamic>? initialData;

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  final GlobalKey<FormState> _key = GlobalKey<FormState>();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _place = TextEditingController();
  final TextEditingController _note = TextEditingController();
  String _type = 'expense';
  String _category = 'Food';
  DateTime _dt = DateTime.now();
  bool _loading = false;
  bool get _isEditing => widget.transactionId != null;

  @override
  void initState() {
    super.initState();
    final Map<String, dynamic>? data = widget.initialData;
    if (data == null) return;
    _amount.text = asDouble(data['amount']).toStringAsFixed(0);
    _place.text = (data['place'] as String?) ?? '';
    _note.text = (data['note'] as String?) ?? '';
    _type = (data['type'] as String?) ?? 'expense';
    _category = (data['category'] as String?) ?? 'Food';
    final Timestamp? timestamp = data['dateTime'] as Timestamp?;
    if (timestamp != null) {
      _dt = timestamp.toDate();
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _place.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDt() async {
    final DateTime now = DateTime.now();
    final DateTime? date = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
      initialDate: _dt,
    );
    if (date == null || !mounted) return;
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dt),
    );
    if (time == null) return;
    setState(
      () => _dt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    setState(() => _loading = true);
    final DocumentReference<Map<String, dynamic>> transactionRef =
        FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userId)
            .collection('transactions')
            .doc(widget.transactionId);
    
    final double amountValue = double.parse(_amount.text.trim());
    final Map<String, dynamic> payload = <String, dynamic>{
      'amount': amountValue,
      'type': _type,
      'category': _category,
      'place': _place.text.trim(),
      'note': _note.text.trim(),
      'dateTime': Timestamp.fromDate(_dt),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (_isEditing) {
      await transactionRef.update(payload);
    } else {
      await transactionRef.set(<String, dynamic>{
        ...payload,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    // Trigger local budget check to send immediate notification
    if (_type == 'expense') {
      AlertService.instance.checkBudgetAlerts(widget.userId, _category, amountValue);
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(top: 60),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1E26) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Form(
        key: _key,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isEditing ? 'Edit transaction' : 'Add transaction',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  _typeBtn(
                    'expense',
                    'Expense',
                    Icons.receipt_long_outlined,
                    const Color(0xFFFBEAF0),
                    const Color(0xFF993556),
                  ),
                  const SizedBox(width: 10),
                  _typeBtn(
                    'income',
                    'Income',
                    Icons.payments_outlined,
                    const Color(0xFFEAF3DE),
                    const Color(0xFF3B6D11),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _amount,
                keyboardType: TextInputType.number,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  labelText: 'Amount (UGX)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  filled: true,
                ),
                validator: (String? v) {
                  final double? p = double.tryParse(v ?? '');
                  return (p == null || p <= 0) ? 'Enter valid amount' : null;
                },
              ),
              const SizedBox(height: 12),
              Text('Category', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.2,
                children: kCategories.map((String cat) {
                  final bool sel = _category == cat;
                  final Color bg = sel
                      ? kNavyCard
                      : (kCategoryColors[cat] ?? const Color(0xFFF1EFE8));
                  final Color fg = sel
                      ? Colors.white
                      : (kCategoryIconColors[cat] ?? const Color(0xFF5F5E5A));
                  return GestureDetector(
                    onTap: () => setState(() => _category = cat),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(10),
                        border: sel
                            ? Border.all(color: kTeal, width: 1.5)
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          kCategoryAssetIcons.containsKey(cat)
                              ? Image.asset(
                                  kCategoryAssetIcons[cat]!,
                                  width: 20,
                                  height: 20,
                                )
                              : Text(
                                  kCategoryEmojis[cat] ?? '💰',
                                  style: const TextStyle(fontSize: 14),
                                ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              cat,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: fg,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _place,
                decoration: InputDecoration(
                  labelText: 'Place',
                  prefixIcon: const Icon(Icons.location_on_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  filled: true,
                ),
                validator: (String? v) =>
                    (v == null || v.isEmpty) ? 'Place is required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _note,
                decoration: InputDecoration(
                  labelText: 'Note (optional)',
                  prefixIcon: const Icon(Icons.sticky_note_2_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  filled: true,
                ),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: _pickDt,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withOpacity(0.4),
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(Icons.calendar_today_outlined, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          DateFormat('EEE, d MMM y • h:mm a').format(_dt),
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                      const Icon(Icons.chevron_right, size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _loading ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kNavyCard,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Save transaction',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeBtn(
    String type,
    String label,
    IconData icon,
    Color bg,
    Color fg,
  ) {
    final bool sel = _type == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _type = type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: sel ? kNavyCard : bg,
            borderRadius: BorderRadius.circular(12),
            border: sel ? Border.all(color: kTeal, width: 1.5) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 16, color: sel ? Colors.white : fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: sel ? Colors.white : fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
