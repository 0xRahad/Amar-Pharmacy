import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/app_database.dart';
import '../../../data/models/purchase_models.dart';
import '../../../data/providers.dart';

final purchasesProvider = StreamProvider.autoDispose<List<PurchaseSummary>>(
  (ref) => ref.watch(purchaseRepositoryProvider).watchAll(),
);

final suppliersProvider = StreamProvider.autoDispose<List<Party>>(
  (ref) => ref.watch(partyRepositoryProvider).watch(PartyType.supplier),
);
