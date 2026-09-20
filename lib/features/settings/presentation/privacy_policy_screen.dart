import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/primer_widgets.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const sections = <(String, String)>[
    (
      'Data collection',
      'KeepSub does not collect, transmit, sell, or share personal data. It has no account, backend, analytics, advertising SDK, or internet permission.',
    ),
    (
      'Data stored on your device',
      'Subscription names, prices, renewal dates, categories, websites, notes, payment history, and preferences are stored only in the app’s local SQLite database. Android backup and device transfer are disabled for this data.',
    ),
    (
      'Notifications',
      'If you enable reminders, KeepSub asks Android for notification permission and schedules renewal reminders locally. Notification settings and schedules stay on your device.',
    ),
    (
      'External websites',
      'Opening a subscription website hands the address to your browser. The destination website and browser operate under their own privacy policies.',
    ),
    (
      'Your choices',
      'You can edit or delete subscriptions at any time. Uninstalling KeepSub or clearing its app storage removes all locally stored KeepSub data.',
    ),
    (
      'Contact',
      'Questions about this policy can be raised through github.com/bunnyvibe9/KeepSub/issues. Do not include personal subscription data in a public issue.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Privacy policy'),
      leading: BackButton(
        onPressed: () =>
            context.canPop() ? context.pop() : context.go('/settings'),
      ),
    ),
    body: ContentWidth(
      maxWidth: 680,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'KeepSub Privacy Policy',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Effective September 18, 2026',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          for (final section in sections) ...[
            Text(section.$1, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(section.$2),
            const SizedBox(height: 24),
          ],
        ],
      ),
    ),
  );
}
