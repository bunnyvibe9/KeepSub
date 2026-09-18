import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/primer_widgets.dart';
import '../../../core/notifications/notification_service.dart';
import '../../subscriptions/domain/subscription_values.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;
  bool _permissionDenied = false;
  Future<void> _update({
    String? theme,
    bool? remindersEnabled,
    int? reminderDays,
    String? currency,
  }) async {
    setState(() => _busy = true);
    if (remindersEnabled == true) {
      try {
        final allowed = await ref
            .read(notificationServiceProvider)
            .requestPermission();
        if (!mounted) return;
        if (!allowed) {
          setState(() {
            _busy = false;
            _permissionDenied = true;
          });
          showMessage(
            context,
            'Notifications are disabled. Allow them in Android settings to enable reminders.',
          );
          return;
        }
        _permissionDenied = false;
      } catch (_) {
        if (mounted) {
          setState(() => _busy = false);
          showMessage(
            context,
            'Couldn’t enable notifications. Please try again.',
          );
        }
        return;
      }
    }
    if (!mounted) return;
    await runMutation(
      context,
      () => ref
          .read(settingsRepositoryProvider)
          .update(
            theme: theme,
            remindersEnabled: remindersEnabled,
            reminderDays: reminderDays,
            currency: currency,
          ),
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Settings'),
      leading: BackButton(
        onPressed: () => context.canPop() ? context.pop() : context.go('/'),
      ),
    ),
    body: ref
        .watch(settingsProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              LoadError(onRetry: () => ref.invalidate(settingsProvider)),
          data: (settings) => ContentWidth(
            maxWidth: 560,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SectionHeader(title: 'Appearance'),
                const SizedBox(height: 16),
                PrimerDropdown<String>(
                  label: 'Theme',
                  value: settings.theme,
                  items: const [
                    DropdownMenuItem(value: 'system', child: Text('System')),
                    DropdownMenuItem(value: 'light', child: Text('Light')),
                    DropdownMenuItem(value: 'dark', child: Text('Dark')),
                  ],
                  onChanged: _busy ? null : (value) => _update(theme: value),
                ),
                const SizedBox(height: 28),
                const SectionHeader(title: 'Notifications'),
                const SizedBox(height: 12),
                PrimerCard(
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Enable renewal reminder'),
                        subtitle: const Text(
                          'A reminder before your next payment.',
                        ),
                        value: settings.remindersEnabled,
                        onChanged: _busy
                            ? null
                            : (value) => _update(remindersEnabled: value),
                      ),
                      const SizedBox(height: 16),
                      PrimerDropdown<int>(
                        label: 'Reminder timing',
                        value: settings.reminderDays,
                        items: [
                          for (final days in [1, 3, 7])
                            DropdownMenuItem(
                              value: days,
                              child: Text(
                                '$days ${days == 1 ? 'day' : 'days'} before',
                              ),
                            ),
                        ],
                        onChanged: _busy
                            ? null
                            : (value) => _update(reminderDays: value),
                      ),
                    ],
                  ),
                ),
                if (_permissionDenied || settings.remindersEnabled)
                  TextButton(
                    onPressed: () => runMutation(
                      context,
                      () =>
                          ref.read(notificationServiceProvider).openSettings(),
                    ),
                    child: const Text('Open Android notification settings'),
                  ),
                const SizedBox(height: 28),
                const SectionHeader(title: 'Currency'),
                const SizedBox(height: 16),
                PrimerDropdown<String>(
                  label: 'Default currency',
                  value: settings.defaultCurrency,
                  items: [
                    for (final currency in currencies)
                      DropdownMenuItem(value: currency, child: Text(currency)),
                  ],
                  onChanged: _busy ? null : (value) => _update(currency: value),
                ),
                const SizedBox(height: 24),
                const SectionHeader(title: 'About'),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  minTileHeight: 48,
                  title: const Text('Privacy policy'),
                  subtitle: const Text('How SubTrack handles your data'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/privacy'),
                ),
                const SizedBox(height: 16),
                Text(
                  'Your subscriptions stay on this device.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
  );
}
