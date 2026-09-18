import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../subscriptions/domain/subscription_values.dart';
import '../../subscriptions/providers/subscription_providers.dart';

final upcomingSubscriptionsProvider = Provider<AsyncValue<List<Subscription>>>(
  (ref) => ref
      .watch(subscriptionsProvider)
      .whenData(
        (items) => items
            .where((sub) => sub.status == SubscriptionStatus.active)
            .take(5)
            .toList(),
      ),
);
