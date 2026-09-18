import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/renewal_dates.dart';
import '../domain/subscription_values.dart';

class SubscriptionRepository {
  SubscriptionRepository(this.db);
  final AppDatabase db;

  Stream<List<Subscription>> watchAll() =>
      (db.select(db.subscriptions)..orderBy([
            (t) => OrderingTerm.asc(t.nextPaymentDate),
            (t) => OrderingTerm.asc(t.name),
          ]))
          .watch();
  Future<List<Subscription>> getAll() => db.select(db.subscriptions).get();
  Future<Subscription?> getById(int id) => (db.select(
    db.subscriptions,
  )..where((t) => t.id.equals(id))).getSingleOrNull();
  Stream<List<RenewalRecord>> watchHistory() => (db.select(
    db.subscriptionPayments,
  )..orderBy([(t) => OrderingTerm.desc(t.paymentDate)])).watch();

  Future<int> save(SubscriptionDraft draft, {int? id, DateTime? now}) async {
    _validate(draft);
    return db.transaction(() async {
      await advanceRenewals(now: now);
      final existing = id == null ? null : await getById(id);
      if (id != null && existing == null) {
        throw StateError('Subscription no longer exists.');
      }
      final date = dateOnly(draft.nextPaymentDate);
      final sameDate =
          existing != null && dateOnly(existing.nextPaymentDate) == date;
      final values = SubscriptionsCompanion(
        name: Value(draft.name.trim()),
        amountMinor: Value(draft.amountMinor),
        currencyCode: Value(draft.currencyCode),
        billingCycle: Value(draft.billingCycle),
        billingInterval: Value(
          draft.billingCycle.months(draft.billingInterval),
        ),
        nextPaymentDate: Value(date),
        billingAnchorDay: Value(
          sameDate ? existing.billingAnchorDay : date.day,
        ),
        category: Value(draft.category),
        autoRenew: Value(draft.autoRenew),
        websiteUrl: Value(draft.websiteUrl.trim()),
        note: Value(draft.note.trim()),
        createdAt: Value(existing?.createdAt ?? now ?? DateTime.now()),
        updatedAt: Value(now ?? DateTime.now()),
      );
      final savedId = id ?? await db.into(db.subscriptions).insert(values);
      if (id != null) {
        await (db.update(
          db.subscriptions,
        )..where((t) => t.id.equals(id))).write(values);
      }
      await advanceRenewals(now: now);
      return savedId;
    });
  }

  Future<void> setStatus(
    int id,
    SubscriptionStatus status, {
    DateTime? now,
  }) async {
    final sub = await getById(id);
    if (sub == null) throw StateError('Subscription no longer exists.');
    var next = sub.nextPaymentDate;
    final today = dateOnly(now ?? DateTime.now());
    // Resuming does not invent renewals for the time a subscription was paused.
    if (status == SubscriptionStatus.active) {
      while (next.isBefore(today)) {
        next = nextPaymentDate(
          next,
          sub.billingCycle,
          interval: sub.billingInterval,
          anchorDay: sub.billingAnchorDay,
        );
      }
    }
    await (db.update(db.subscriptions)..where((t) => t.id.equals(id))).write(
      SubscriptionsCompanion(
        status: Value(status),
        nextPaymentDate: Value(next),
        updatedAt: Value(now ?? DateTime.now()),
      ),
    );
  }

  Future<void> delete(int id) async {
    await (db.delete(db.subscriptions)..where((t) => t.id.equals(id))).go();
  }

  Future<void> advanceRenewals({DateTime? now}) => db.transaction(() async {
    final today = dateOnly(now ?? DateTime.now());
    final subscriptions = await (db.select(
      db.subscriptions,
    )..where((t) => t.status.equalsValue(SubscriptionStatus.active))).get();
    for (final sub in subscriptions) {
      var next = sub.nextPaymentDate;
      var status = sub.status;
      if (!next.isBefore(today)) continue;
      while (next.isBefore(today)) {
        await db
            .into(db.subscriptionPayments)
            .insert(
              SubscriptionPaymentsCompanion.insert(
                subscriptionId: sub.id,
                amountMinor: sub.amountMinor,
                currencyCode: sub.currencyCode,
                paymentDate: next,
                createdAt: now ?? DateTime.now(),
              ),
              mode: InsertMode.insertOrIgnore,
            );
        if (!sub.autoRenew) {
          status = SubscriptionStatus.cancelled;
          break;
        }
        next = nextPaymentDate(
          next,
          sub.billingCycle,
          interval: sub.billingInterval,
          anchorDay: sub.billingAnchorDay,
        );
      }
      await (db.update(
        db.subscriptions,
      )..where((t) => t.id.equals(sub.id))).write(
        SubscriptionsCompanion(
          nextPaymentDate: Value(next),
          status: Value(status),
          updatedAt: Value(now ?? DateTime.now()),
        ),
      );
    }
  });

  void _validate(SubscriptionDraft draft) {
    if (draft.name.trim().isEmpty || draft.name.trim().length > 200) {
      throw ArgumentError('Enter a name up to 200 characters.');
    }
    if (draft.amountMinor < 0 || draft.amountMinor > 999999999999) {
      throw ArgumentError('Enter a valid non-negative price.');
    }
    if (!currencies.contains(draft.currencyCode)) {
      throw ArgumentError('Choose a currency.');
    }
    if (!categories.contains(draft.category)) {
      throw ArgumentError('Choose a category.');
    }
    if (draft.billingInterval < 1 || draft.billingInterval > 120) {
      throw ArgumentError('Use an interval from 1 to 120 months.');
    }
    if (draft.nextPaymentDate.year < 2000 ||
        draft.nextPaymentDate.year > 2100) {
      throw ArgumentError('Choose a date between 2000 and 2100.');
    }
    if (!isValidWebsite(draft.websiteUrl)) {
      throw ArgumentError('Enter an http or https website URL.');
    }
    if (draft.note.length > 2000) {
      throw ArgumentError('Keep notes within 2,000 characters.');
    }
  }
}
