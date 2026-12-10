import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/notifications/notification_service.dart';
import '../features/settings/providers/settings_provider.dart';
import '../features/subscriptions/providers/subscription_providers.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class KeepSubApp extends ConsumerStatefulWidget {
  const KeepSubApp({super.key});
  @override
  ConsumerState<KeepSubApp> createState() => _KeepSubAppState();
}

class _KeepSubAppState extends ConsumerState<KeepSubApp>
    with WidgetsBindingObserver {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  Timer? _midnight;
  String? _lastWarning;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(notificationServiceProvider).onTap = (id) =>
        ref.read(routerProvider).go('/subscriptions/$id');
    _scheduleMidnight();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    _midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () {
        ref.invalidate(initializationProvider);
        _scheduleMidnight();
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(initializationProvider);
      _scheduleMidnight();
    }
  }

  Future<void> _syncReminders() async {
    final subscriptions = ref.read(subscriptionsProvider).asData?.value;
    final settings = ref.read(settingsProvider).asData?.value;
    if (subscriptions == null || settings == null) return;
    final warning = await ref
        .read(notificationServiceProvider)
        .synchronize(subscriptions, settings);
    if (!mounted) return;
    if (warning != null && warning != _lastWarning) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _messenger.currentState?.showSnackBar(
            SnackBar(content: Text(warning)),
          );
        }
      });
    }
    _lastWarning = warning;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(subscriptionsProvider, (_, value) {
      if (value.hasValue) _syncReminders();
    });
    ref.listen(settingsProvider, (_, value) {
      if (value.hasValue) _syncReminders();
    });
    final selectedTheme = ref.watch(settingsProvider).asData?.value.theme;
    final nord = selectedTheme?.startsWith('nord-') ?? false;
    return MaterialApp.router(
      title: 'KeepSub',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messenger,
      theme: AppTheme.build(Brightness.light, nord: nord),
      darkTheme: AppTheme.build(Brightness.dark, nord: nord),
      themeMode: switch (selectedTheme) {
        'light' || 'rain-light' || 'nord-light' => ThemeMode.light,
        'dark' || 'rain-dark' || 'nord-dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      routerConfig: ref.watch(routerProvider),
    );
  }
}
