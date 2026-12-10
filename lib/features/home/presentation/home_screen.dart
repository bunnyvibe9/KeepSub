import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/widgets/primer_widgets.dart';
import '../../../core/widgets/subscription_widgets.dart';
import '../../calendar/providers/calendar_providers.dart';
import '../../settings/providers/settings_provider.dart';
import '../../subscriptions/domain/payment_occurrence.dart';
import '../../subscriptions/providers/subscription_providers.dart';
import '../providers/home_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  DateTime? _selectedMonth;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final month = _selectedMonth ?? DateTime(now.year, now.month);
    final thisMonth = now.year == month.year && now.month == month.month;
    final payments = ref.watch(monthlyPaymentsProvider(month));
    final upcoming = ref.watch(upcomingSubscriptionsProvider);
    final currency =
        ref.watch(settingsProvider).asData?.value.defaultCurrency ?? 'THB';
    return Scaffold(
      appBar: AppBar(
        title: const Text('KeepSub'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SectionHeader(
              title: 'Overview',
              subtitle: 'Your recurring spending, at a glance.',
            ),
            const SizedBox(height: 20),
            if (demoEnabled) ...[
              Text(
                'Demo build · sample subscriptions',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
            ],
            PrimerCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          thisMonth
                              ? 'This month'
                              : DateFormat.yMMMM().format(month),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                              ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Previous month',
                        onPressed: month.year <= 2000 && month.month == 1
                            ? null
                            : () => setState(
                                () => _selectedMonth = DateTime(
                                  month.year,
                                  month.month - 1,
                                ),
                              ),
                        icon: const Icon(Icons.chevron_left, size: 20),
                      ),
                      IconButton(
                        tooltip: 'Next month',
                        onPressed: month.year >= 2100 && month.month == 12
                            ? null
                            : () => setState(
                                () => _selectedMonth = DateTime(
                                  month.year,
                                  month.month + 1,
                                ),
                              ),
                        icon: const Icon(Icons.chevron_right, size: 20),
                      ),
                    ],
                  ),
                  payments.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(16),
                      child: LinearProgressIndicator(),
                    ),
                    error: (_, _) => LoadError(
                      onRetry: () => ref.invalidate(initializationProvider),
                    ),
                    data: (items) {
                      final totals = monthlyTotals(items);
                      if (totals.isEmpty) totals[currency] = 0;
                      final count = items
                          .map((item) => item.subscription.id)
                          .toSet()
                          .length;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final entry in totals.entries)
                            PriceText(
                              amountMinor: entry.value,
                              currencyCode: entry.key,
                              large: true,
                            ),
                          const SizedBox(height: 8),
                          Text(
                            '$count ${count == 1 ? 'subscription' : 'subscriptions'}',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Divider(),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 14,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Due in ${DateFormat.MMMM().format(month)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(
              title: 'Upcoming payments',
              action: TextButton(
                onPressed: () => context.go('/subscriptions'),
                child: const Text('See all'),
              ),
            ),
            const SizedBox(height: 10),
            upcoming.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => LoadError(
                onRetry: () => ref.invalidate(initializationProvider),
              ),
              data: (items) => items.isEmpty
                  ? EmptyState(
                      title:
                          (ref
                                  .watch(subscriptionsProvider)
                                  .asData
                                  ?.value
                                  .isEmpty ??
                              true)
                          ? 'No subscriptions yet'
                          : 'No upcoming payments',
                      message:
                          'Track your recurring services and upcoming payments.',
                    )
                  : PrimerCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (
                            var index = 0;
                            index < items.length;
                            index++
                          ) ...[
                            if (index > 0) const Divider(),
                            SubscriptionListTile(
                              subscription: items[index],
                              upcoming: true,
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 24),
            PrimerButton(
              label: 'Add subscription',
              icon: Icons.add,
              onPressed: () => context.push('/subscriptions/new'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
