import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/primer_widgets.dart';
import '../../../core/widgets/subscription_widgets.dart';
import '../domain/subscription_values.dart';
import '../providers/subscription_providers.dart';

class SubscriptionsScreen extends ConsumerStatefulWidget {
  const SubscriptionsScreen({super.key});
  @override
  ConsumerState<SubscriptionsScreen> createState() =>
      _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends ConsumerState<SubscriptionsScreen> {
  final _search = TextEditingController();
  SubscriptionStatus? _status;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Subscriptions')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add subscription',
        onPressed: () => context.push('/subscriptions/new'),
        child: const Icon(Icons.add),
      ),
      body: ContentWidth(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    const SectionHeader(
                      title: 'Your services',
                      subtitle:
                          'Search and manage your recurring subscriptions.',
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search subscriptions',
                        labelText: 'Search subscriptions',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () => setState(_search.clear),
                                icon: const Icon(Icons.close, size: 18),
                              ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final status in <SubscriptionStatus?>[
                            null,
                            ...SubscriptionStatus.values,
                          ])
                            OutlinedButton(
                              onPressed: () => setState(() => _status = status),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                foregroundColor: _status == status
                                    ? colors.onPrimaryContainer
                                    : colors.onSurfaceVariant,
                                backgroundColor: _status == status
                                    ? colors.primaryContainer
                                    : null,
                                side: BorderSide(
                                  color: _status == status
                                      ? colors.secondary
                                      : colors.outline,
                                ),
                              ),
                              child: Text(status?.label ?? 'All'),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ref
                .watch(subscriptionsProvider)
                .when(
                  loading: () => const SliverToBoxAdapter(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => SliverToBoxAdapter(
                    child: LoadError(
                      onRetry: () => ref.invalidate(initializationProvider),
                    ),
                  ),
                  data: (items) {
                    final query = _search.text.trim().toLowerCase();
                    final filtered = items
                        .where(
                          (s) =>
                              (_status == null || s.status == _status) &&
                              (s.name.toLowerCase().contains(query) ||
                                  s.category.toLowerCase().contains(query)),
                        )
                        .toList();
                    if (filtered.isEmpty) {
                      return SliverToBoxAdapter(
                        child: EmptyState(
                          title: items.isEmpty
                              ? 'No subscriptions yet'
                              : 'No matching subscriptions',
                          message: items.isEmpty
                              ? 'Track your recurring services and upcoming payments.'
                              : 'Try another search or filter.',
                          action: items.isEmpty
                              ? PrimerButton(
                                  label: 'Add subscription',
                                  icon: Icons.add,
                                  onPressed: () =>
                                      context.push('/subscriptions/new'),
                                )
                              : null,
                        ),
                      );
                    }
                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                      sliver: SliverList.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) => PrimerCard(
                          padding: EdgeInsets.zero,
                          child: SubscriptionListTile(
                            subscription: filtered[index],
                          ),
                        ),
                      ),
                    );
                  },
                ),
          ],
        ),
      ),
    );
  }
}
