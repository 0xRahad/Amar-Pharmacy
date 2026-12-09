import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/remote/supabase_service.dart';

final appInitProvider = FutureProvider<void>((ref) async {
  await SupabaseService.init();
});
