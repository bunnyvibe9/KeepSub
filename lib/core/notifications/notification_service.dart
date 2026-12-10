import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../database/app_database.dart';
import '../utils/money.dart';
import '../utils/renewal_dates.dart';
import '../../features/subscriptions/domain/subscription_values.dart';

final notificationServiceProvider = Provider((ref) => NotificationService());

class RenewalReminder {
  const RenewalReminder({
    required this.subscription,
    required this.paymentDate,
    required this.scheduledDate,
  });
  final Subscription subscription;
  final DateTime paymentDate;
  final tz.TZDateTime scheduledDate;
}

List<RenewalReminder> planReminders(
  List<Subscription> subscriptions,
  int daysBefore,
  tz.Location location,
  DateTime now,
) {
  final reminders = <RenewalReminder>[];
  for (final sub in subscriptions.where(
    (sub) => sub.status == SubscriptionStatus.active,
  )) {
    var payment = sub.nextPaymentDate;
    // ponytail: queue 12 renewals per service (at most 400 alarms); replenish on app open/resume.
    for (var i = 0; i < (sub.autoRenew ? 12 : 1); i++) {
      final scheduled = tz.TZDateTime(
        location,
        payment.year,
        payment.month,
        payment.day - daysBefore,
        9,
      );
      if (scheduled.isAfter(now)) {
        reminders.add(
          RenewalReminder(
            subscription: sub,
            paymentDate: payment,
            scheduledDate: scheduled,
          ),
        );
      }
      payment = nextPaymentDate(
        payment,
        sub.billingCycle,
        interval: sub.billingInterval,
        anchorDay: sub.billingAnchorDay,
      );
    }
  }
  reminders.sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
  return reminders.take(400).toList();
}

class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();
  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _initialization;
  Future<void> _queue = Future.value();
  void Function(int id)? onTap;

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> initialize() async {
    if (!supported) return;
    try {
      await (_initialization ??= _initialize());
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
      onDidReceiveNotificationResponse: (response) =>
          _handlePayload(response.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _handlePayload(launch?.notificationResponse?.payload);
    }
  }

  void _handlePayload(String? payload) {
    final id = int.tryParse(payload ?? '');
    if (id != null && id > 0) onTap?.call(id);
  }

  Future<bool> requestPermission() async {
    if (!supported) return false;
    await initialize();
    return await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        false;
  }

  Future<void> openSettings() async {
    if (!supported) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.openAppNotificationSettings();
  }

  Future<String?> synchronize(
    List<Subscription> subscriptions,
    AppSettings settings,
  ) {
    // Serialize replacement so a slower, older edit cannot restore cancelled reminders.
    final operation = _queue.then((_) => _synchronize(subscriptions, settings));
    _queue = operation.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return operation;
  }

  Future<String?> _synchronize(
    List<Subscription> subscriptions,
    AppSettings settings,
  ) async {
    if (!supported) return null;
    try {
      await initialize();
      await _plugin.cancelAll();
      if (!settings.remindersEnabled) return null;
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (!(await android?.areNotificationsEnabled() ?? false)) {
        return 'Reminders are blocked. Enable notifications in Android settings.';
      }
      final timezone = await FlutterTimezone.getLocalTimezone();
      final location = tz.getLocation(timezone.identifier);
      final reminders = planReminders(
        subscriptions,
        settings.reminderDays,
        location,
        DateTime.now(),
      );
      for (var i = 0; i < reminders.length; i++) {
        final reminder = reminders[i];
        final sub = reminder.subscription;
        await _plugin.zonedSchedule(
          id: i,
          title:
              '${sub.name} ${sub.autoRenew ? 'renews' : 'is due'} in ${settings.reminderDays} ${settings.reminderDays == 1 ? 'day' : 'days'}',
          body:
              '${formatMoney(sub.amountMinor, sub.currencyCode)} · ${DateFormat.MMMd().format(reminder.paymentDate)}',
          scheduledDate: reminder.scheduledDate,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'subscription_renewals',
              'Renewal reminders',
              channelDescription: 'Upcoming subscription payments',
              importance: Importance.defaultImportance,
              priority: Priority.defaultPriority,
              icon: 'ic_notification',
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: '${sub.id}',
        );
      }
      return null;
    } catch (_) {
      return 'Your data is saved, but reminders could not be updated. Reopen KeepSub to retry.';
    }
  }
}
