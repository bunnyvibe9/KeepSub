import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/core/database/app_database.dart';
import 'package:subtrack/features/settings/providers/settings_provider.dart';
import 'package:subtrack/features/subscriptions/data/subscription_repository.dart';
import 'package:subtrack/features/subscriptions/domain/payment_occurrence.dart';
import 'package:subtrack/features/subscriptions/domain/subscription_values.dart';

SubscriptionDraft draft({
  String name = 'ChatGPT Plus',
  int price = 70000,
  String currency = 'THB',
  DateTime? date,
  BillingCycle cycle = BillingCycle.monthly,
  int interval = 1,
  bool autoRenew = true,
}) => SubscriptionDraft(
  name: name,
  amountMinor: price,
  currencyCode: currency,
  billingCycle: cycle,
  billingInterval: interval,
  nextPaymentDate: date ?? DateTime(2026, 1, 31),
  category: 'AI',
  autoRenew: autoRenew,
  note: 'Personal plan',
  websiteUrl: 'https://chatgpt.com',
);

void main() {
  late AppDatabase db;
  late SubscriptionRepository repository;
  final january = DateTime(2026, 1, 1);
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = SubscriptionRepository(db);
  });
  tearDown(() => db.close());

  test(
    'repository creates, reads, updates, streams, and deletes subscriptions',
    () async {
      expect(await repository.watchAll().first, isEmpty);
      final id = await repository.save(draft(), now: january);
      final original = (await repository.getById(id))!;
      expect(original.name, 'ChatGPT Plus');
      expect(original.amountMinor, 70000);
      final changes = repository.watchAll().firstWhere(
        (items) => items.singleOrNull?.name == 'New plan',
      );
      await repository.save(
        draft(name: 'New plan', price: 45025),
        id: id,
        now: january,
      );
      expect((await changes).single.amountMinor, 45025);
      expect((await repository.getById(id))!.createdAt, original.createdAt);
      await repository.delete(id);
      expect(await repository.getById(id), isNull);
      await expectLater(
        repository.save(draft(), id: id, now: january),
        throwsStateError,
      );
    },
  );

  test(
    'overdue renewals catch up exactly once and preserve month-end anchors',
    () async {
      final id = await repository.save(draft(), now: january);
      await repository.advanceRenewals(now: DateTime(2026, 2, 28));
      expect(
        (await repository.getById(id))!.nextPaymentDate,
        DateTime(2026, 2, 28),
      );
      await repository.advanceRenewals(now: DateTime(2026, 3, 1));
      await repository.advanceRenewals(now: DateTime(2026, 3, 1));
      expect(
        (await repository.getById(id))!.nextPaymentDate,
        DateTime(2026, 3, 31),
      );
      expect(
        (await repository.watchHistory().first).map((r) => r.paymentDate),
        [DateTime(2026, 2, 28), DateTime(2026, 1, 31)],
      );
      await repository.delete(id);
      expect(await repository.watchHistory().first, isEmpty);
    },
  );

  test(
    'editing clamped February date keeps the original renewal day',
    () async {
      final id = await repository.save(draft(), now: january);
      await repository.advanceRenewals(now: DateTime(2026, 2, 1));
      await repository.save(
        draft(date: DateTime(2026, 2, 28), price: 80000),
        id: id,
        now: DateTime(2026, 2, 1),
      );
      expect((await repository.getById(id))!.billingAnchorDay, 31);
      await repository.advanceRenewals(now: DateTime(2026, 3, 1));
      expect(
        (await repository.getById(id))!.nextPaymentDate,
        DateTime(2026, 3, 31),
      );
      expect((await repository.watchHistory().first).last.amountMinor, 70000);
    },
  );

  test(
    'paused and cancelled subscriptions stop renewals; resume skips paused months',
    () async {
      final id = await repository.save(draft(), now: january);
      await repository.setStatus(id, SubscriptionStatus.paused, now: january);
      await repository.advanceRenewals(now: DateTime(2026, 4, 1));
      expect(await repository.watchHistory().first, isEmpty);
      await repository.setStatus(
        id,
        SubscriptionStatus.active,
        now: DateTime(2026, 4, 1),
      );
      expect(
        (await repository.getById(id))!.nextPaymentDate,
        DateTime(2026, 4, 30),
      );
      await repository.setStatus(
        id,
        SubscriptionStatus.cancelled,
        now: DateTime(2026, 4, 1),
      );
      expect(
        paymentsInRange(
          await repository.getAll(),
          [],
          DateTime(2026, 4),
          DateTime(2026, 5),
        ),
        isEmpty,
      );
    },
  );

  test('auto-renew off records one final due date', () async {
    final id = await repository.save(draft(autoRenew: false), now: january);
    expect(
      paymentsInRange(
        await repository.getAll(),
        [],
        january,
        DateTime(2027),
      ).length,
      1,
    );
    await repository.advanceRenewals(now: DateTime(2026, 6, 1));
    expect(
      (await repository.getById(id))!.status,
      SubscriptionStatus.cancelled,
    );
    expect((await repository.watchHistory().first).length, 1);
  });

  test(
    'monthly totals use actual due dates and never combine different currencies',
    () async {
      await repository.save(draft(price: 70000), now: january);
      await repository.save(
        draft(
          name: 'Domain',
          price: 35000,
          cycle: BillingCycle.yearly,
          date: DateTime(2026, 3, 15),
        ),
        now: january,
      );
      await repository.save(
        draft(
          name: 'Quarterly',
          price: 9000,
          cycle: BillingCycle.custom,
          interval: 3,
        ),
        now: january,
      );
      await repository.save(
        draft(name: 'USD service', price: 2000, currency: 'USD'),
        now: january,
      );
      await repository.advanceRenewals(now: DateTime(2026, 3, 20));
      final events = paymentsInRange(
        await repository.getAll(),
        await repository.watchHistory().first,
        DateTime(2026, 3),
        DateTime(2026, 4),
      );
      expect(monthlyTotals(events), {'THB': 105000, 'USD': 2000});
      expect(events.length, 3);
      expect(events.where((e) => e.recorded).length, 1);
    },
  );

  test('invalid input is rejected at the repository boundary', () async {
    for (final invalid in [
      draft(name: ' '),
      draft(price: -1),
      draft(currency: 'XYZ'),
      draft(cycle: BillingCycle.custom, interval: 0),
      draft(date: DateTime(1999)),
    ]) {
      await expectLater(
        repository.save(invalid, now: january),
        throwsArgumentError,
      );
    }
    expect(await repository.getAll(), isEmpty);
  });

  test(
    'failed renewal write rolls back creation so a retry cannot duplicate it',
    () async {
      await db.customStatement(
        "CREATE TRIGGER fail_history BEFORE INSERT ON subscription_payments BEGIN SELECT RAISE(ABORT, 'disk error'); END",
      );
      await expectLater(
        repository.save(draft(), now: DateTime(2026, 2, 1)),
        throwsA(isA<Exception>()),
      );
      expect(await repository.getAll(), isEmpty);
    },
  );

  test(
    'subscription data and settings persist across database reopen',
    () async {
      await db.close();
      final directory = await Directory.systemTemp.createTemp('subtrack_test_');
      final file = File('${directory.path}/subtrack.sqlite');
      var disk = AppDatabase(NativeDatabase(file));
      try {
        await SubscriptionRepository(disk).save(draft(), now: january);
        await SettingsRepository(disk).update(
          theme: 'dark',
          currency: 'USD',
          reminderDays: 7,
          remindersEnabled: true,
        );
        await disk.close();
        disk = AppDatabase(NativeDatabase(file));
        expect(
          (await SubscriptionRepository(disk).getAll()).single.name,
          'ChatGPT Plus',
        );
        final settings = await disk.select(disk.preferences).getSingle();
        expect(settings.theme, 'dark');
        expect(settings.defaultCurrency, 'USD');
        expect(settings.reminderDays, 7);
        expect(settings.remindersEnabled, isTrue);
      } finally {
        await disk.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
