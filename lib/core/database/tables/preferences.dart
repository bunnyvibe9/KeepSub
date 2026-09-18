import 'package:drift/drift.dart';

@DataClassName('AppSettings')
class Preferences extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get theme => text().withDefault(const Constant('system'))();
  BoolColumn get remindersEnabled =>
      boolean().withDefault(const Constant(false))();
  IntColumn get reminderDays => integer().withDefault(const Constant(3))();
  TextColumn get defaultCurrency => text().withDefault(const Constant('THB'))();
  @override
  Set<Column> get primaryKey => {id};
}
