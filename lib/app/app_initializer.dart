import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../data/remote/supabase_service.dart';

final appInitProvider = FutureProvider<void>((ref) async {
  await ref.watch(settingsProvider.future);
  await SupabaseService.init();
});
