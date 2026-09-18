import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/database/app_database.dart';
import '../../../core/widgets/primer_widgets.dart';
import '../domain/subscription_values.dart';
import '../providers/subscription_providers.dart';

class SubscriptionActions extends ConsumerStatefulWidget {
  const SubscriptionActions({
    super.key,
    required this.subscription,
    this.allowDelete = false,
  });
  final Subscription subscription;
  final bool allowDelete;
  @override
  ConsumerState<SubscriptionActions> createState() =>
      _SubscriptionActionsState();
}

class _SubscriptionActionsState extends ConsumerState<SubscriptionActions> {
  bool _busy = false;
  Future<void> _change({bool delete = false}) async {
    final confirmed = await confirmDestructive(
      context,
      title: delete ? 'Delete subscription?' : 'Cancel subscription?',
      message: delete
          ? 'Remove ${widget.subscription.name} and its renewal history from this device? This cannot be undone.'
          : 'Mark ${widget.subscription.name} as cancelled and stop reminders? You still need to cancel billing with the service provider.',
      action: delete ? 'Delete subscription' : 'Cancel subscription',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    final repository = ref.read(subscriptionRepositoryProvider);
    final success = await runMutation(
      context,
      () => delete
          ? repository.delete(widget.subscription.id)
          : repository.setStatus(
              widget.subscription.id,
              SubscriptionStatus.cancelled,
            ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (success) {
      showMessage(
        context,
        delete ? 'Subscription deleted.' : 'Marked as cancelled in SubTrack.',
      );
      context.go(
        delete ? '/subscriptions' : '/subscriptions/${widget.subscription.id}',
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Divider(),
      const SizedBox(height: 20),
      if (widget.subscription.status != SubscriptionStatus.cancelled)
        PrimerButton(
          label: 'Cancel subscription',
          danger: true,
          onPressed: _busy ? null : () => _change(),
        ),
      if (widget.allowDelete) ...[
        const SizedBox(height: 12),
        PrimerButton(
          label: 'Delete subscription',
          icon: Icons.delete_outline,
          danger: true,
          onPressed: _busy ? null : () => _change(delete: true),
        ),
      ],
    ],
  );
}
