import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../subscriptions/domain/payment_occurrence.dart';
import '../../subscriptions/providers/subscription_providers.dart';

final monthlyPaymentsProvider =
    Provider.family<AsyncValue<List<PaymentOccurrence>>, DateTime>((
      ref,
      month,
    ) {
      final subscriptions = ref.watch(subscriptionsProvider);
      final history = ref.watch(renewalHistoryProvider);
      if (subscriptions.hasError) {
        return AsyncError(subscriptions.error!, subscriptions.stackTrace!);
      }
      if (history.hasError) {
        return AsyncError(history.error!, history.stackTrace!);
      }
      if (!subscriptions.hasValue || !history.hasValue) {
        return const AsyncLoading();
      }
      return AsyncData(
        paymentsInRange(
          subscriptions.requireValue,
          history.requireValue,
          DateTime(month.year, month.month),
          DateTime(month.year, month.month + 1),
        ),
      );
    });
