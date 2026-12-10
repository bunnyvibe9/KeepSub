import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/primer_widgets.dart';
import '../../../core/database/database_provider.dart';
import '../../subscriptions/providers/subscription_providers.dart';
import '../data/backup_service.dart';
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

  Future<void> _backup({required bool restore}) async {
    final storage = kIsWeb ? 'in this browser' : 'on this device';
    setState(() => _busy = true);
    try {
      final service = BackupService(ref.read(databaseProvider));
      if (restore) {
        final file = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: ['json'],
        );
        if (file == null || !mounted) return;
        final bytes = BytesBuilder();
        await for (final chunk in file.readAsByteStream()) {
          if (bytes.length + chunk.length > 10 * 1024 * 1024) {
            throw const FormatException('File too large');
          }
          bytes.add(chunk);
        }
        final contents = utf8.decode(bytes.takeBytes());
        if (!mounted) return;
        final reminderNote = NotificationService.supported
            ? ' Reminders will be turned off and can be enabled again in Settings.'
            : '';
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Replace all data?'),
            content: Text(
              'This replaces all subscriptions, history and settings $storage.'
              '$reminderNote',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Replace data'),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
        await service.restore(contents);
        ref.invalidate(initializationProvider);
        if (mounted) {
          showMessage(
            context,
            NotificationService.supported
                ? 'Backup restored. Enable reminders again if needed.'
                : 'Backup restored.',
          );
        }
      } else {
        final contents = await service.export();
        final result = await FilePicker.saveFile(
          fileName: 'keepsub-backup.json',
          bytes: utf8.encode(contents),
          mimeType: 'application/json',
        );
        if (mounted && (kIsWeb || result != null)) {
          showMessage(
            context,
            kIsWeb
                ? 'Backup download started. Keep the file somewhere safe.'
                : 'Backup saved. Keep it somewhere safe.',
          );
        }
      }
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          restore
              ? 'Could not restore backup. Your existing data was not changed.'
              : 'Could not save backup. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
                  value: switch (settings.theme) {
                    'light' => 'rain-light',
                    'dark' => 'rain-dark',
                    _ => settings.theme,
                  },
                  items: const [
                    DropdownMenuItem(value: 'system', child: Text('System')),
                    DropdownMenuItem(
                      value: 'rain-light',
                      child: Text('Rain Light'),
                    ),
                    DropdownMenuItem(
                      value: 'rain-dark',
                      child: Text('Rain Dark'),
                    ),
                    DropdownMenuItem(
                      value: 'nord-light',
                      child: Text('Nord Light'),
                    ),
                    DropdownMenuItem(
                      value: 'nord-dark',
                      child: Text('Nord Dark'),
                    ),
                  ],
                  onChanged: _busy ? null : (value) => _update(theme: value),
                ),
                const SizedBox(height: 8),
                Text(
                  'Rain or Nord · System follows your device using Rain.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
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
                        subtitle: Text(
                          NotificationService.supported
                              ? 'A reminder before your next payment.'
                              : 'Renewal reminders are available in the Android app.',
                        ),
                        value: settings.remindersEnabled,
                        onChanged: _busy || !NotificationService.supported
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
                        onChanged: _busy || !NotificationService.supported
                            ? null
                            : (value) => _update(reminderDays: value),
                      ),
                    ],
                  ),
                ),
                if (NotificationService.supported &&
                    (_permissionDenied || settings.remindersEnabled))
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
                const SectionHeader(title: 'Backup'),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Save backup'),
                  subtitle: const Text(
                    'Export subscriptions, history and settings to a file',
                  ),
                  trailing: const Icon(Icons.file_upload_outlined),
                  onTap: _busy ? null : () => _backup(restore: false),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Restore backup'),
                  subtitle: const Text(
                    'Replace local KeepSub data from a backup file',
                  ),
                  trailing: const Icon(Icons.file_download_outlined),
                  onTap: _busy ? null : () => _backup(restore: true),
                ),
                Text(
                  'Backup files are not encrypted. Store them somewhere private.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 24),
                const SectionHeader(title: 'About'),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  minTileHeight: 48,
                  title: const Text('Privacy policy'),
                  subtitle: const Text('How KeepSub handles your data'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/privacy'),
                ),
                const SizedBox(height: 16),
                Text(
                  kIsWeb
                      ? 'Your subscriptions stay in this browser.'
                      : 'Your subscriptions stay on this device.',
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
