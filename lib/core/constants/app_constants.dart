import 'dart:ui';

class AppConstants {
  AppConstants._();

  static const String appName = 'Amar Pharmacy';
  static const String appVersion = '1.0.0';

  static const Duration syncInterval = Duration(minutes: 5);
  static const Duration connectivityCheckInterval = Duration(seconds: 10);

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  static const Size minWindowSize = Size(1100, 700);
  static const Size initialWindowSize = Size(1360, 840);
}
