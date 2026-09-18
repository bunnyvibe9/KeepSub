import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/notifications/notification_service.dart';
import '../features/settings/providers/settings_provider.dart';
import '../features/subscriptions/providers/subscription_providers.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class SubTrackApp extends ConsumerStatefulWidget {
  const SubTrackApp({super.key});
  @override
  ConsumerState<SubTrackApp> createState() => _SubTrackAppState();
}

class _SubTrackAppState extends ConsumerState<SubTrackApp>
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
    return MaterialApp.router(
      title: 'SubTrack',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messenger,
      theme: AppTheme.build(Brightness.light),
      darkTheme: AppTheme.build(Brightness.dark),
      themeMode: switch (ref.watch(settingsProvider).asData?.value.theme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      routerConfig: ref.watch(routerProvider),
    );
  }
}
