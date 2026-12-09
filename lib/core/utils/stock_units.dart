import '../constants/medicine_options.dart';
import '../strings/app_strings.dart';
import '../localization/translator.dart';

typedef StockAmount = ({int quantity, int loose});

class StockUnits {
  StockUnits._();

  static StockAmount normalize({
    required int quantity,
    required int loose,
    required int perUnit,
  }) {
    final total = quantity * perUnit + loose;
    return (quantity: total ~/ perUnit, loose: total % perUnit);
  }

  static int toLoose({
    required int quantity,
    required int loose,
    required int perUnit,
  }) {
    return quantity * perUnit + loose;
  }

  static StockAmount? deductLoose({
    required int quantity,
    required int loose,
    required int perUnit,
    required int sold,
  }) {
    final total = toLoose(quantity: quantity, loose: loose, perUnit: perUnit);
    if (sold < 0 || sold > total) return null;
    return normalize(quantity: 0, loose: total - sold, perUnit: perUnit);
  }

  static String format({
    required String unit,
    required int quantity,
    int loose = 0,
    int? perUnit,
  }) {
    if (unit != MedicineOptions.strip || perUnit == null || perUnit < 1) {
      return '$quantity ${tr(unit)}';
    }
    final stock = normalize(quantity: quantity, loose: loose, perUnit: perUnit);
    final base = '${stock.quantity} ${tr(unit)}';
    return stock.loose == 0
        ? base
        : '$base + ${stock.loose} ${tr(AppStrings.tablets)}';
  }
}
