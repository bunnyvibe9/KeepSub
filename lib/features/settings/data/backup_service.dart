import 'dart:convert';
import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../../subscriptions/domain/subscription_values.dart';

class BackupService {
  BackupService(this.db);
  final AppDatabase db;

  Future<String> export() => db.transaction(
    () async => jsonEncode({
      'format': 'KeepSub',
      'version': 1,
      'subscriptions': (await db.select(db.subscriptions).get())
          .map((s) => s.toJson())
          .toList(),
      'payments': (await db.select(db.subscriptionPayments).get())
          .map((p) => p.toJson())
          .toList(),
      'settings': (await db.select(db.preferences).getSingle()).toJson(),
    }),
  );

  Future<void> restore(String contents) async {
    final json = jsonDecode(contents) as Map<String, dynamic>;
    if (json['format'] != 'KeepSub' || json['version'] != 1) {
      throw const FormatException('Unsupported backup format.');
    }
    final subscriptions = (json['subscriptions'] as List)
        .map((e) => Subscription.fromJson(e as Map<String, dynamic>))
        .toList();
    final payments = (json['payments'] as List)
        .map((e) => RenewalRecord.fromJson(e as Map<String, dynamic>))
        .toList();
    final settings = AppSettings.fromJson(
      json['settings'] as Map<String, dynamic>,
    );
    final ids = <int>{};
    for (final s in subscriptions) {
      if (s.id <= 0 ||
          !ids.add(s.id) ||
          s.name.trim().isEmpty ||
          s.name.length > 200 ||
          s.amountMinor < 0 ||
          s.amountMinor > 999999999999 ||
          !currencies.contains(s.currencyCode) ||
          !categories.contains(s.category) ||
          s.billingInterval < 1 ||
          s.billingInterval > 120 ||
          s.billingAnchorDay < 1 ||
          s.billingAnchorDay > 31 ||
          s.nextPaymentDate.year < 2000 ||
          s.nextPaymentDate.year > 2100 ||
          !isValidWebsite(s.websiteUrl) ||
          s.note.length > 2000) {
        throw const FormatException('Invalid subscription.');
      }
    }
    final paymentIds = <int>{};
    for (final p in payments) {
      if (p.id <= 0 ||
          !paymentIds.add(p.id) ||
          !ids.contains(p.subscriptionId) ||
          p.amountMinor < 0 ||
          p.amountMinor > 999999999999 ||
          !currencies.contains(p.currencyCode) ||
          p.paymentDate.year < 2000 ||
          p.paymentDate.year > 2100) {
        throw const FormatException('Invalid payment history.');
      }
    }
    if (settings.id != 1 ||
        ![
          'system',
          'light',
          'dark',
          'rain-light',
          'rain-dark',
          'nord-light',
          'nord-dark',
        ].contains(settings.theme) ||
        ![1, 3, 7].contains(settings.reminderDays) ||
        !currencies.contains(settings.defaultCurrency)) {
      throw const FormatException('Invalid settings.');
    }
    await db.transaction(() async {
      await db.delete(db.subscriptionPayments).go();
      await db.delete(db.subscriptions).go();
      for (final subscription in subscriptions) {
        await db.into(db.subscriptions).insert(subscription);
      }
      for (final payment in payments) {
        await db.into(db.subscriptionPayments).insert(payment);
      }
      await db
          .update(db.preferences)
          .replace(settings.copyWith(remindersEnabled: false));
    });
  }
}
