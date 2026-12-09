import 'package:intl/intl.dart';

import '../constants/app_constants.dart';

class Money {
  Money._();

  static const int _minorUnits = 100;

  static String symbol = AppConstants.currency;

  static final NumberFormat _display = NumberFormat.decimalPattern('en_IN')
    ..maximumFractionDigits = 2;

  static int? parse(String input) {
    final value = double.tryParse(input.trim());
    if (value == null || value < 0) return null;
    return (value * _minorUnits).round();
  }

  static String edit(int minor) => (minor / _minorUnits).toStringAsFixed(2);

  static String format(int minor) =>
      '$symbol ${_display.format(minor / _minorUnits)}';
}
