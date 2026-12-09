import 'dart:ui';

class AppConstants {
  AppConstants._();

  static const String appName = 'Amar Pharmacy';
  static const String appVersion = '1.0.0';

  static const Duration syncInterval = Duration(minutes: 5);
  static const Duration connectivityCheckInterval = Duration(seconds: 10);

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
