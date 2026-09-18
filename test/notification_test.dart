import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/core/database/app_database.dart';
import 'package:subtrack/core/notifications/notification_service.dart';
import 'package:subtrack/features/subscriptions/domain/subscription_values.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

Subscription subscription({
  int id = 1,
  SubscriptionStatus status = SubscriptionStatus.active,
  bool autoRenew = true,
  DateTime? date,
}) => Subscription(
  id: id,
  name: 'ChatGPT Plus',
  amountMinor: 70000,
  currencyCode: 'THB',
  billingCycle: BillingCycle.monthly,
  billingInterval: 1,
  nextPaymentDate: date ?? DateTime(2026, 9, 20),
  billingAnchorDay: date?.day ?? 20,
  category: 'AI',
  autoRenew: autoRenew,
  status: status,
  websiteUrl: '',
  note: '',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  setUpAll(tz_data.initializeTimeZones);
  test(
    'reminders use the selected lead time at 9 AM in the device timezone',
    () {
      final zone = tz.getLocation('Asia/Bangkok');
      for (final days in [1, 3, 7]) {
        final reminders = planReminders(
          [subscription()],
          days,
          zone,
          DateTime.utc(2026, 9, 1),
        );
        expect(
          reminders.first.scheduledDate,
          tz.TZDateTime(zone, 2026, 9, 20 - days, 9),
        );
        expect(reminders.first.scheduledDate.toUtc().hour, 2);
        expect(reminders.length, 12);
      }
    },
  );
  test(
    'cancelled/paused subscriptions have no reminders; non-renewing has one',
    () {
      final reminders = planReminders(
        [
          subscription(status: SubscriptionStatus.cancelled),
          subscription(status: SubscriptionStatus.paused),
          subscription(id: 3, autoRenew: false),
        ],
        3,
        tz.UTC,
        DateTime.utc(2026, 9, 1),
      );
      expect(reminders.length, 1);
      expect(reminders.single.subscription.id, 3);
    },
  );
  test('expired reminders are skipped, not sent immediately', () {
    final reminders = planReminders(
      [subscription()],
      3,
      tz.UTC,
      DateTime.utc(2026, 9, 18),
    );
    expect(reminders.first.paymentDate, DateTime(2026, 10, 20));
    expect(
      reminders.every(
        (r) => r.scheduledDate.isAfter(DateTime.utc(2026, 9, 18)),
      ),
      isTrue,
    );
  });
  test('DST transition keeps 9 AM local calendar time', () {
    final zone = tz.getLocation('America/New_York');
    final reminders = planReminders(
      [subscription(date: DateTime(2026, 3, 10))],
      3,
      zone,
      DateTime.utc(2026, 3, 1),
    );
    expect(reminders.first.scheduledDate, tz.TZDateTime(zone, 2026, 3, 7, 9));
    expect(reminders[1].scheduledDate, tz.TZDateTime(zone, 2026, 4, 7, 9));
    expect(reminders.first.scheduledDate.timeZoneOffset.inHours, -5);
    expect(reminders[1].scheduledDate.timeZoneOffset.inHours, -4);
  });
  test(
    'the queue retains the earliest payments within Android alarm limits',
    () {
      final reminders = planReminders(
        [for (var id = 1; id <= 50; id++) subscription(id: id)],
        3,
        tz.UTC,
        DateTime.utc(2026, 9, 1),
      );
      expect(reminders.length, 400);
      for (var i = 1; i < reminders.length; i++) {
        expect(
          reminders[i].scheduledDate.isBefore(reminders[i - 1].scheduledDate),
          isFalse,
        );
      }
    },
  );
}
