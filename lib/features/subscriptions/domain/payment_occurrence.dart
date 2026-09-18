import '../../../core/database/app_database.dart';
import '../../../core/utils/renewal_dates.dart';
import 'subscription_values.dart';

class PaymentOccurrence {
  const PaymentOccurrence({
    required this.subscription,
    required this.date,
    required this.amountMinor,
    required this.currencyCode,
    this.recorded = false,
  });
  final Subscription subscription;
  final DateTime date;
  final int amountMinor;
  final String currencyCode;
  final bool recorded;
}

List<PaymentOccurrence> paymentsInRange(
  List<Subscription> subscriptions,
  List<RenewalRecord> history,
  DateTime start,
  DateTime end,
) {
  final result = <PaymentOccurrence>[];
  final byId = {for (final sub in subscriptions) sub.id: sub};
  for (final record in history) {
    final sub = byId[record.subscriptionId];
    if (sub != null &&
        !record.paymentDate.isBefore(start) &&
        record.paymentDate.isBefore(end)) {
      result.add(
        PaymentOccurrence(
          subscription: sub,
          date: record.paymentDate,
          amountMinor: record.amountMinor,
          currencyCode: record.currencyCode,
          recorded: true,
        ),
      );
    }
  }
  for (final sub in subscriptions.where(
    (s) => s.status == SubscriptionStatus.active,
  )) {
    var date = sub.nextPaymentDate;
    while (date.isBefore(end)) {
      if (!date.isBefore(start)) {
        result.add(
          PaymentOccurrence(
            subscription: sub,
            date: date,
            amountMinor: sub.amountMinor,
            currencyCode: sub.currencyCode,
          ),
        );
      }
      if (!sub.autoRenew) break;
      date = nextPaymentDate(
        date,
        sub.billingCycle,
        interval: sub.billingInterval,
        anchorDay: sub.billingAnchorDay,
      );
    }
  }
  result.sort((a, b) {
    final byDate = a.date.compareTo(b.date);
    return byDate == 0
        ? a.subscription.name.compareTo(b.subscription.name)
        : byDate;
  });
  return result;
}

Map<String, int> monthlyTotals(Iterable<PaymentOccurrence> payments) {
  final totals = <String, int>{};
  for (final payment in payments) {
    totals.update(
      payment.currencyCode,
      (value) => value + payment.amountMinor,
      ifAbsent: () => payment.amountMinor,
    );
  }
  return totals;
}
