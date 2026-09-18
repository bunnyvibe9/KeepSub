import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/demo_seed.dart';
import '../data/subscription_repository.dart';

const demoEnabled = kDebugMode && bool.fromEnvironment('SUBTRACK_DEMO');

final subscriptionRepositoryProvider = Provider(
  (ref) => SubscriptionRepository(ref.watch(databaseProvider)),
);

final initializationProvider = FutureProvider<void>((ref) async {
  final repository = ref.watch(subscriptionRepositoryProvider);
  if (demoEnabled) await seedDemo(repository);
  await repository.advanceRenewals();
});

final subscriptionsProvider = StreamProvider<List<Subscription>>((ref) async* {
  await ref.watch(initializationProvider.future);
  yield* ref.watch(subscriptionRepositoryProvider).watchAll();
});

final renewalHistoryProvider = StreamProvider<List<RenewalRecord>>((
  ref,
) async* {
  await ref.watch(initializationProvider.future);
  yield* ref.watch(subscriptionRepositoryProvider).watchHistory();
});

final subscriptionProvider = Provider.family<AsyncValue<Subscription?>, int>(
  (ref, id) => ref.watch(subscriptionsProvider).whenData((items) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }),
);
