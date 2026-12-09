class BatchNumber {
  BatchNumber._();

  static const int _sequenceWidth = 3;

  static String prefix(DateTime date) {
    final year = (date.year % 100).toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return 'B-$year$month$day-';
  }

  static String format(DateTime date, int sequence) {
    return '${prefix(date)}${sequence.toString().padLeft(_sequenceWidth, '0')}';
  }

  static int? sequence(String number, String prefix) {
    if (!number.startsWith(prefix)) return null;
    return int.tryParse(number.substring(prefix.length));
  }
}
