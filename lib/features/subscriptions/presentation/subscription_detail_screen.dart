import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/primer_widgets.dart';
import '../../../core/widgets/subscription_widgets.dart';
import '../domain/subscription_values.dart';
import '../providers/subscription_providers.dart';
import 'subscription_actions.dart';

class SubscriptionDetailScreen extends ConsumerStatefulWidget {
  const SubscriptionDetailScreen({super.key, required this.id});
  final int id;
  @override
  ConsumerState<SubscriptionDetailScreen> createState() =>
      _SubscriptionDetailScreenState();
}

class _SubscriptionDetailScreenState
    extends ConsumerState<SubscriptionDetailScreen> {
  int _tab = 0;
  bool _busy = false;

  Future<void> _openWebsite(String website) async {
    try {
      if (!await launchUrl(
            Uri.parse(website),
            mode: LaunchMode.externalApplication,
          ) &&
          mounted) {
        showMessage(context, 'No browser is available to open this website.');
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Couldn’t open the website. Try again.');
      }
    }
  }

  Future<void> _toggleStatus(Subscription sub) async {
    setState(() => _busy = true);
    await runMutation(
      context,
      () => ref
          .read(subscriptionRepositoryProvider)
          .setStatus(
            sub.id,
            sub.status == SubscriptionStatus.active
                ? SubscriptionStatus.paused
                : SubscriptionStatus.active,
          ),
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Subscription'),
      leading: BackButton(
        onPressed: () =>
            context.canPop() ? context.pop() : context.go('/subscriptions'),
      ),
    ),
    body: ref
        .watch(subscriptionProvider(widget.id))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              LoadError(onRetry: () => ref.invalidate(initializationProvider)),
          data: (sub) => sub == null
              ? EmptyState(
                  title: 'Subscription not found',
                  message: 'It may have been deleted.',
                  action: PrimerButton(
                    label: 'View subscriptions',
                    onPressed: () => context.go('/subscriptions'),
                  ),
                )
              : ContentWidth(
                  maxWidth: 640,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      PrimerCard(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ServiceIcon(category: sub.category, size: 48),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sub.name,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 6),
                                  PriceText(
                                    amountMinor: sub.amountMinor,
                                    currencyCode: sub.currencyCode,
                                    suffix: sub.billingCycle.priceSuffix(
                                      sub.billingInterval,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  CategoryBadge(
                                    label: sub.status.label,
                                    status: sub.status,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      DefaultTabController(
                        length: 3,
                        initialIndex: _tab,
                        child: TabBar(
                          onTap: (index) => setState(() => _tab = index),
                          tabs: const [
                            Tab(text: 'Overview'),
                            Tab(text: 'History'),
                            Tab(text: 'Notes'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_tab == 0) _Overview(subscription: sub),
                      if (_tab == 1) _history(),
                      if (_tab == 2)
                        PrimerCard(
                          child: SelectableText(
                            sub.note.isEmpty
                                ? 'No notes yet. Add a note when editing this subscription.'
                                : sub.note,
                          ),
                        ),
                      const SizedBox(height: 24),
                      TextButton.icon(
                        onPressed: sub.websiteUrl.isEmpty
                            ? null
                            : () => _openWebsite(sub.websiteUrl),
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: const Text('Open website'),
                      ),
                      const SizedBox(height: 8),
                      PrimerButton(
                        label: 'Edit subscription',
                        icon: Icons.edit_outlined,
                        primary: false,
                        onPressed: () =>
                            context.push('/subscriptions/${sub.id}/edit'),
                      ),
                      const SizedBox(height: 12),
                      PrimerButton(
                        label: sub.status == SubscriptionStatus.active
                            ? 'Pause subscription'
                            : sub.status == SubscriptionStatus.paused
                            ? 'Resume subscription'
                            : 'Reactivate subscription',
                        primary: false,
                        onPressed: _busy ? null : () => _toggleStatus(sub),
                      ),
                      const SizedBox(height: 24),
                      SubscriptionActions(subscription: sub),
                    ],
                  ),
                ),
        ),
  );

  Widget _history() => ref
      .watch(renewalHistoryProvider)
      .when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            LoadError(onRetry: () => ref.invalidate(renewalHistoryProvider)),
        data: (records) {
          final history = records
              .where((record) => record.subscriptionId == widget.id)
              .toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Scheduled renewals recorded by KeepSub. Payment is not verified.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              if (history.isEmpty)
                const EmptyState(
                  title: 'No renewal history yet',
                  message: 'Past renewal dates will appear here.',
                  icon: Icons.history,
                )
              else
                PrimerCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < history.length; i++) ...[
                        if (i > 0) ...[
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 12),
                        ],
                        _DetailField(
                          label: DateFormat.yMMMd().format(
                            history[i].paymentDate,
                          ),
                          value: formatMoney(
                            history[i].amountMinor,
                            history[i].currencyCode,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      );
}

class _Overview extends StatelessWidget {
  const _Overview({required this.subscription});
  final Subscription subscription;
  @override
  Widget build(BuildContext context) {
    final sub = subscription;
    final fields = [
      (
        'Next payment',
        sub.status == SubscriptionStatus.active
            ? DateFormat.yMMMd().format(sub.nextPaymentDate)
            : '—',
      ),
      (
        'Billing cycle',
        sub.billingCycle == BillingCycle.custom
            ? 'Every ${sub.billingInterval} months'
            : sub.billingCycle.label,
      ),
      ('Auto renew', sub.autoRenew ? 'On' : 'Off'),
      ('Category', sub.category),
      ('Created', DateFormat.yMMMd().format(sub.createdAt)),
    ];
    return PrimerCard(
      child: Column(
        children: [
          for (var i = 0; i < fields.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 14),
            ],
            _DetailField(label: fields[i].$1, value: fields[i].$2),
          ],
        ],
      ),
    );
  }
}

class _DetailField extends StatelessWidget {
  const _DetailField({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) {
    final caption = Text(
      label,
      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
    final content = Text(value, style: Theme.of(context).textTheme.titleSmall);
    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth < 320 ||
              MediaQuery.textScalerOf(context).scale(14) > 20
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [caption, const SizedBox(height: 4), content],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: caption),
                const SizedBox(width: 20),
                Flexible(child: content),
              ],
            ),
    );
  }
}
