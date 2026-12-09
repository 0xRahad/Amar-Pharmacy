import 'dart:ui';

class AppConstants {
  AppConstants._();

  static const String appName = 'Amar Pharmacy';

  static const String currency = '৳';

  static const int lowStockThreshold = 20;
  static const int expiryWarningDays = 90;

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://rgmmxtwjtxidxkjtuest.supabase.co',
  );
  static const String supabaseKey = String.fromEnvironment(
    'SUPABASE_KEY',
    defaultValue: 'sb_publishable_BYTlE2HV_K6v78eyuc3ofw_1Sj2pCZ-',
  );

  static const Size minWindowSize = Size(1100, 700);
  static const Size initialWindowSize = Size(1360, 840);
}
