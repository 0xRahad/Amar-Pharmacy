import '../../../core/strings/app_strings.dart';

enum AccountPeriod { today, week, month, year, all }

const List<String> accountPeriodLabels = [
  AppStrings.today,
  AppStrings.last7Days,
  AppStrings.thisMonth,
  AppStrings.thisYear,
  AppStrings.allTime,
];

(DateTime?, DateTime?) accountPeriodRange(AccountPeriod period) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final tomorrow = today.add(const Duration(days: 1));
  return switch (period) {
    AccountPeriod.today => (today, tomorrow),
    AccountPeriod.week => (today.subtract(const Duration(days: 6)), tomorrow),
    AccountPeriod.month => (
      DateTime(today.year, today.month),
      DateTime(today.year, today.month + 1),
    ),
    AccountPeriod.year => (DateTime(today.year), DateTime(today.year + 1)),
    AccountPeriod.all => (null, null),
  };
}
