import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../subscriptions/domain/subscription_values.dart';

final settingsProvider = StreamProvider<AppSettings>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.preferences).watchSingle();
});

final settingsRepositoryProvider = Provider(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

class SettingsRepository {
  SettingsRepository(this.db);
  final AppDatabase db;

  Future<void> update({
    String? theme,
    bool? remindersEnabled,
    int? reminderDays,
    String? currency,
  }) async {
    if (theme != null &&
        ![
          'system',
          'light',
          'dark',
          'rain-light',
          'rain-dark',
          'nord-light',
          'nord-dark',
        ].contains(theme)) {
      throw ArgumentError('Invalid theme.');
    }
    if (reminderDays != null && ![1, 3, 7].contains(reminderDays)) {
      throw ArgumentError('Invalid reminder timing.');
    }
    if (currency != null && !currencies.contains(currency)) {
      throw ArgumentError('Invalid currency.');
    }
    await (db.update(db.preferences)..where((p) => p.id.equals(1))).write(
      PreferencesCompanion(
        theme: theme == null ? const Value.absent() : Value(theme),
        remindersEnabled: remindersEnabled == null
            ? const Value.absent()
            : Value(remindersEnabled),
        reminderDays: reminderDays == null
            ? const Value.absent()
            : Value(reminderDays),
        defaultCurrency: currency == null
            ? const Value.absent()
            : Value(currency),
      ),
    );
  }
}
