enum BillingCycle {
  monthly('Monthly'),
  yearly('Yearly'),
  custom('Custom');

  const BillingCycle(this.label);
  final String label;

  int months(int interval) => switch (this) {
    monthly => 1,
    yearly => 12,
    custom => interval,
  };
  String priceSuffix(int interval) => switch (this) {
    monthly => 'month',
    yearly => 'year',
    custom => '$interval months',
  };
}

enum SubscriptionStatus {
  active('Active'),
  paused('Paused'),
  cancelled('Cancelled');

  const SubscriptionStatus(this.label);
  final String label;
}

const categories = [
  'AI',
  'Entertainment',
  'Cloud',
  'Development',
  'Domain',
  'Storage',
  'Productivity',
  'Other',
];
const currencies = ['THB', 'USD', 'EUR', 'GBP', 'JPY', 'SGD', 'AUD', 'CAD'];

class SubscriptionDraft {
  const SubscriptionDraft({
    required this.name,
    required this.amountMinor,
    required this.currencyCode,
    required this.billingCycle,
    required this.billingInterval,
    required this.nextPaymentDate,
    required this.category,
    this.autoRenew = true,
    this.websiteUrl = '',
    this.note = '',
  });
  final String name;
  final int amountMinor;
  final String currencyCode;
  final BillingCycle billingCycle;
  final int billingInterval;
  final DateTime nextPaymentDate;
  final String category;
  final bool autoRenew;
  final String websiteUrl;
  final String note;
}
