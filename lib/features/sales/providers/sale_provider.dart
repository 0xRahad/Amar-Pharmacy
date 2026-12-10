import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/app_database.dart';
import '../../../data/models/sale_models.dart';
import '../../../data/providers.dart';

final sellableProvider = FutureProvider.autoDispose
    .family<List<SellableMedicine>, String>(
      (ref, query) => ref.watch(saleRepositoryProvider).searchSellable(query),
    );

final customersProvider = StreamProvider.autoDispose<List<Party>>(
  (ref) => ref.watch(partyRepositoryProvider).watch(PartyType.customer),
);
