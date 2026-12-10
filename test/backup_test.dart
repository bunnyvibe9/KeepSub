import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/core/database/app_database.dart';
import 'package:subtrack/features/settings/data/backup_service.dart';
import 'package:subtrack/features/settings/providers/settings_provider.dart';
import 'package:subtrack/features/subscriptions/data/subscription_repository.dart';
import 'package:subtrack/features/subscriptions/domain/subscription_values.dart';

void main() {
  late AppDatabase db;
  late BackupService backup;
  late SubscriptionRepository subscriptions;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    backup = BackupService(db);
    subscriptions = SubscriptionRepository(db);
  });
  tearDown(() => db.close());

  test(
    'round trip restores subscriptions, history and settings with reminders off',
    () async {
      await subscriptions.save(
        SubscriptionDraft(
          name: 'Example',
          amountMinor: 1234,
          currencyCode: 'THB',
          billingCycle: BillingCycle.monthly,
          billingInterval: 1,
          nextPaymentDate: DateTime(2026, 1, 31),
          category: 'AI',
        ),
        now: DateTime(2026, 1, 1),
      );
      await subscriptions.advanceRenewals(now: DateTime(2026, 2, 1));
      await SettingsRepository(
        db,
      ).update(theme: 'nord-dark', remindersEnabled: true);
      final before = await subscriptions.getAll();
      final history = await subscriptions.watchHistory().first;
      final contents = await backup.export();
      await subscriptions.delete(before.single.id);
      await backup.restore(contents);
      expect(await subscriptions.getAll(), before);
      expect(await subscriptions.watchHistory().first, history);
      final settings = await db.select(db.preferences).getSingle();
      expect(settings.theme, 'nord-dark');
      expect(settings.remindersEnabled, false);
    },
  );

  test(
    'invalid backup and constraint failure leave existing data untouched',
    () async {
      await subscriptions.save(
        SubscriptionDraft(
          name: 'Existing',
          amountMinor: 100,
          currencyCode: 'THB',
          billingCycle: BillingCycle.monthly,
          billingInterval: 1,
          nextPaymentDate: DateTime(2026, 1, 1),
          category: 'AI',
        ),
        now: DateTime(2026, 1, 1),
      );
      await subscriptions.advanceRenewals(now: DateTime(2026, 2, 1));
      final original = await backup.export();
      final invalid = jsonDecode(original) as Map<String, dynamic>;
      invalid['version'] = 99;
      await expectLater(
        backup.restore(jsonEncode(invalid)),
        throwsFormatException,
      );
      final duplicate = jsonDecode(original) as Map<String, dynamic>;
      final payments = duplicate['payments'] as List;
      final copy = Map<String, dynamic>.from(payments.first as Map);
      copy['id'] = 999;
      payments.add(copy);
      await expectLater(
        backup.restore(jsonEncode(duplicate)),
        throwsA(anything),
      );
      expect(await backup.export(), original);
    },
  );
}
