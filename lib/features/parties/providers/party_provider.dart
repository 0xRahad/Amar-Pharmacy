import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/app_database.dart';
import '../../../data/models/party_models.dart';
import '../../../data/providers.dart';

typedef PartyListQuery = ({PartyType type, String search, bool duesOnly});

final partyListProvider = StreamProvider.autoDispose
    .family<List<PartySummary>, PartyListQuery>(
      (ref, query) => ref
          .watch(partyRepositoryProvider)
          .watchSummaries(
            type: query.type,
            query: query.search,
            duesOnly: query.duesOnly,
          ),
    );

final partyDetailProvider = FutureProvider.autoDispose
    .family<PartyDetail?, int>(
      (ref, id) => ref.watch(partyRepositoryProvider).detail(id),
    );
