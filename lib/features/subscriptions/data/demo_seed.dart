import '../../../core/utils/renewal_dates.dart';
import '../domain/subscription_values.dart';
import 'subscription_repository.dart';

Future<void> seedDemo(SubscriptionRepository repository) async {
  if ((await repository.getAll()).isNotEmpty) return;
  final now = dateOnly(DateTime.now());
  for (final (name, price, category, offset, website) in [
    ('ChatGPT Plus', 700, 'AI', 2, 'https://chatgpt.com'),
    ('Netflix', 419, 'Entertainment', 6, 'https://netflix.com'),
    ('VPS (DigitalOcean)', 171, 'Cloud', 12, 'https://digitalocean.com'),
    ('GitHub Copilot', 349, 'Development', 16, 'https://github.com'),
    ('mydomain.com', 350, 'Domain', 24, ''),
  ]) {
    await repository.save(
      SubscriptionDraft(
        name: name,
        amountMinor: price * 100,
        currencyCode: 'THB',
        billingCycle: category == 'Domain'
            ? BillingCycle.yearly
            : BillingCycle.monthly,
        billingInterval: 1,
        nextPaymentDate: DateTime(now.year, now.month, now.day + offset),
        category: category,
        websiteUrl: website,
        note: 'Demo subscription',
      ),
    );
  }
}
