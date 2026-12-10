import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../database/app_database.dart';
import '../utils/money.dart';
import '../utils/renewal_dates.dart';
import '../../features/subscriptions/domain/subscription_values.dart';

class ServiceIcon extends StatelessWidget {
  const ServiceIcon({super.key, required this.category, this.size = 38});
  final String category;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primaryContainer,
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Icon(
      switch (category) {
        'AI' => Icons.auto_awesome_outlined,
        'Cloud' => Icons.cloud_outlined,
        'Domain' => Icons.language,
        'Entertainment' => Icons.movie_outlined,
        'Development' => Icons.code,
        'Storage' => Icons.folder_outlined,
        'Productivity' => Icons.task_alt,
        _ => Icons.apps_outlined,
      },
      size: size * .5,
      color: Theme.of(context).colorScheme.onPrimaryContainer,
    ),
  );
}

class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.label, this.status});
  final String label;
  final SubscriptionStatus? status;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tone = switch (status) {
      SubscriptionStatus.active => colors.tertiary,
      SubscriptionStatus.cancelled => colors.error,
      _ => colors.onSurfaceVariant,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: status == null
            ? colors.surfaceContainerHighest
            : tone.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: status == null
              ? tone
              : Color.alphaBlend(
                  colors.brightness == Brightness.light
                      ? Colors.black.withValues(alpha: .3)
                      : Colors.white.withValues(alpha: .55),
                  tone,
                ),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class PriceText extends StatelessWidget {
  const PriceText({
    super.key,
    required this.amountMinor,
    required this.currencyCode,
    this.suffix,
    this.large = false,
  });
  final int amountMinor;
  final String currencyCode;
  final String? suffix;
  final bool large;
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: formatMoney(amountMinor, currencyCode)),
        if (suffix != null)
          TextSpan(
            text: ' / $suffix',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    ),
    style: large
        ? Theme.of(context).textTheme.headlineMedium
        : Theme.of(context).textTheme.titleSmall,
  );
}

class SubscriptionListTile extends StatelessWidget {
  const SubscriptionListTile({
    super.key,
    required this.subscription,
    this.paymentDate,
    this.amountMinor,
    this.currencyCode,
    this.upcoming = false,
    this.recorded = false,
  });
  final Subscription subscription;
  final DateTime? paymentDate;
  final int? amountMinor;
  final String? currencyCode;
  final bool upcoming;
  final bool recorded;
  @override
  Widget build(BuildContext context) {
    final sub = subscription;
    final date = paymentDate ?? sub.nextPaymentDate;
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          hoverColor: Theme.of(context).colorScheme.surfaceContainerHigh,
          onTap: () => context.push('/subscriptions/${sub.id}'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ServiceIcon(category: sub.category),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sub.name,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 3),
                      PriceText(
                        amountMinor: amountMinor ?? sub.amountMinor,
                        currencyCode: currencyCode ?? sub.currencyCode,
                        suffix: upcoming
                            ? null
                            : sub.billingCycle.priceSuffix(sub.billingInterval),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        upcoming
                            ? '${DateFormat.MMMd().format(date)} · ${relativeDate(date, DateTime.now())}'
                            : recorded
                            ? 'Renewal: ${DateFormat.yMMMd().format(date)}'
                            : sub.status == SubscriptionStatus.active
                            ? 'Next: ${DateFormat.yMMMd().format(date)}'
                            : sub.status.label,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (!upcoming) ...[
                        const SizedBox(height: 8),
                        CategoryBadge(label: sub.category),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
