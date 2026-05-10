import 'package:intl/intl.dart';

double asDouble(Object? v) => v is num ? v.toDouble() : 0;

String formatCurrency(double amount) => NumberFormat.compactCurrency(
      decimalDigits: 1,
      symbol: 'UGX ',
    ).format(amount);

String formatShortCurrency(double amount) =>
    NumberFormat.compactCurrency(decimalDigits: 0, symbol: '').format(amount);
