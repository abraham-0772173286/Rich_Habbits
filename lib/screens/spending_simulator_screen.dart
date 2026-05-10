import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/utils.dart';

class SpendingSimulatorScreen extends StatefulWidget {
  const SpendingSimulatorScreen({
    required this.initialDailySpend,
    required this.initialBalanceLeft,
    required this.initialDaysLeft,
    required this.todayExpenses,
    required this.monthlySpent,
    super.key,
  });
  final double initialDailySpend;
  final double initialBalanceLeft;
  final int initialDaysLeft;
  final List<Map<String, dynamic>> todayExpenses;
  final double monthlySpent;

  @override
  State<SpendingSimulatorScreen> createState() =>
      _SpendingSimulatorScreenState();
}

class _SpendingSimulatorScreenState extends State<SpendingSimulatorScreen> {
  late double _daily;
  late double _balance;
  late double _days;

  @override
  void initState() {
    _daily = widget.initialDailySpend.clamp(1000, 500000);
    _balance = widget.initialBalanceLeft.clamp(0, 10000000);
    _days = widget.initialDaysLeft.toDouble().clamp(1, 31);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final double projected = _daily * _days;
    final double burnRate = _balance <= 0
        ? 100
        : (projected / _balance * 100).clamp(0, 100);
    final _RiskLevel risk = _computeRisk(projected, _balance);
    final int willLast = _daily <= 0
        ? 999
        : (_balance / _daily).floor().clamp(0, 365);

    return Scaffold(
      appBar: AppBar(title: const Text('Spending coach')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: risk.bgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: risk.color.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: <Widget>[
                Icon(risk.icon, color: risk.color, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    risk.headline,
                    style: TextStyle(
                      color: risk.color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _simMetric(
                  context: context,
                  icon: Icons.account_balance_wallet_rounded,
                  label: 'Balance left',
                  value: formatCurrency(_balance),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _simMetric(
                  context: context,
                  icon: Icons.calendar_today_rounded,
                  label: 'Days it will last',
                  value: willLast >= 999 ? '30+' : '$willLast',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        'Monthly burn rate',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        '${burnRate.toStringAsFixed(0)}%',
                        style: TextStyle(
                          color: risk.color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: burnRate / 100,
                      minHeight: 10,
                      color: risk.color,
                      backgroundColor: risk.color.withValues(alpha: 0.12),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Spending simulator',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Drag to see risk level in real time',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  _slider(
                    context: context,
                    label: 'Daily spend',
                    value: _daily,
                    min: 1000,
                    max: 500000,
                    display: formatCurrency(_daily),
                    onChanged: (double v) => setState(() => _daily = v),
                  ),
                  _slider(
                    context: context,
                    label: 'Balance left',
                    value: _balance,
                    min: 0,
                    max: 10000000,
                    display: formatCurrency(_balance),
                    onChanged: (double v) => setState(() => _balance = v),
                  ),
                  _slider(
                    context: context,
                    label: 'Days left this month',
                    value: _days,
                    min: 1,
                    max: 31,
                    display: '${_days.round()} days',
                    onChanged: (double v) => setState(() => _days = v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Quick scenarios',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: _scenarioBtn(
                  context: context,
                  label: 'Living frugal',
                  icon: Icons.savings_outlined,
                  color: kTeal,
                  onTap: () => setState(() {
                    _daily = 8000;
                    _days = 22;
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _scenarioBtn(
                  context: context,
                  label: 'Average',
                  icon: Icons.person_outline_rounded,
                  color: kWarning,
                  onTap: () => setState(() {
                    _daily = 22000;
                    _days = 22;
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _scenarioBtn(
                  context: context,
                  label: 'Splurge',
                  icon: Icons.local_fire_department_outlined,
                  color: kDanger,
                  onTap: () => setState(() {
                    _daily = 60000;
                    _days = 22;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kNavyCard,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Row(
                  children: <Widget>[
                    Icon(Icons.smart_toy_outlined, color: kTealLight, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Coach says',
                      style: TextStyle(color: Color(0x99FFFFFF), fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _coachAdvice(risk, widget.monthlySpent),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Alert levels',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _legend('Safe — money lasts the month', kTeal),
                  _legend('Warning — burning through cash fast', kWarning),
                  _legend('Danger — reduce spend now', kDanger),
                  _legend(
                    'Broke mode — urgent action needed',
                    Colors.pinkAccent,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _simMetric({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 18, color: kTeal),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(label, style: Theme.of(context).textTheme.labelSmall),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slider({
    required BuildContext context,
    required String label,
    required double value,
    required double min,
    required double max,
    required String display,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              Text(
                display,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: kTeal,
              thumbColor: kNavyCard,
              inactiveTrackColor: kTeal.withValues(alpha: 0.15),
              overlayColor: kTeal.withValues(alpha: 0.1),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _scenarioBtn({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: <Widget>[
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: <Widget>[
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  _RiskLevel _computeRisk(double projected, double balance) {
    if (balance <= 0 || projected > balance * 1.4) {
      return const _RiskLevel(
        'Broke mode — you are cooked fam',
        Colors.pinkAccent,
        Color(0x22FF4081),
        Icons.warning_amber_rounded,
      );
    }
    if (projected > balance) {
      return const _RiskLevel(
        'Danger — reduce spend immediately',
        kDanger,
        Color(0x22E24B4A),
        Icons.error_outline_rounded,
      );
    }
    if (projected > balance * 0.75) {
      return const _RiskLevel(
        'Warning — burning through cash fast',
        kWarning,
        Color(0x22EF9F27),
        Icons.report_problem_outlined,
      );
    }
    return const _RiskLevel(
      'Safe — money should last this month',
      kTeal,
      Color(0x221D9E75),
      Icons.check_circle_outline_rounded,
    );
  }

  String _coachAdvice(_RiskLevel risk, double monthlySpent) {
    if (risk.color == Colors.pinkAccent) {
      return 'Cut non-essential spending now. Prioritise food and transport only. No cap — you are almost out.';
    }
    if (risk.color == kDanger) {
      return 'You are likely to run out of money. Reduce daily spend by at least 35% starting today.';
    }
    if (risk.color == kWarning) {
      return 'Try cutting your biggest spend category by 20–30% to stay on track this month.';
    }
    if (monthlySpent > 0) {
      return 'Good pace. Keep tracking expenses daily and avoid sudden large purchases. You got this.';
    }
    return 'Add more transactions so coaching becomes more accurate.';
  }
}

class _RiskLevel {
  const _RiskLevel(this.headline, this.color, this.bgColor, this.icon);
  final String headline;
  final Color color;
  final Color bgColor;
  final IconData icon;
}
