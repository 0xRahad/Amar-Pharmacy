import '../../../core/localization/translator.dart';
import '../../../core/strings/app_strings.dart';
import '../../../data/models/report_models.dart';
import '../../../shared/widgets/alert_list.dart';
import '../../../shared/widgets/status_badge.dart';

class AlertItems {
  AlertItems._();

  static const int _soonDays = 30;
  static const int _warningDays = 60;

  static AlertListItem expiring(ExpiringBatch batch) {
    final days = batch.expiryDate.difference(DateTime.now()).inDays;
    final expired = batch.expiryDate.isBefore(DateTime.now());
    return AlertListItem(
      title: batch.medicineName,
      subtitle:
          '${tr(AppStrings.batchLabel).replaceFirst('%s', batch.batchNumber)} · ${batch.quantity} ${tr(batch.unit)}',
      badge: expired
          ? AppStrings.expired
          : tr(AppStrings.daysLeft).replaceFirst('%s', '${days + 1}'),
      tone: expired || days <= _soonDays
          ? StatusBadgeTone.error
          : days <= _warningDays
          ? StatusBadgeTone.warning
          : StatusBadgeTone.info,
    );
  }

  static AlertListItem lowStock(StockItem item) {
    return AlertListItem(
      title: item.medicineName,
      subtitle: tr(item.unit),
      badge: tr(AppStrings.unitsLeft).replaceFirst('%s', '${item.stock}'),
      tone: item.stock <= 0 ? StatusBadgeTone.error : StatusBadgeTone.warning,
    );
  }
}
