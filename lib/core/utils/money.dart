class Money {
  Money._();

  static const int _minorUnits = 100;

  static int? parse(String input) {
    final value = double.tryParse(input.trim());
    if (value == null || value < 0) return null;
    return (value * _minorUnits).round();
  }

  static String edit(int minor) => (minor / _minorUnits).toStringAsFixed(2);
}
