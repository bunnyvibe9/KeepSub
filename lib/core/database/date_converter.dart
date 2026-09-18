import 'package:drift/drift.dart';

/// A renewal is a calendar date, not an instant that shifts when travelling.
class DateOnlyConverter extends TypeConverter<DateTime, String> {
  const DateOnlyConverter();
  @override
  DateTime fromSql(String fromDb) => DateTime.parse(fromDb);
  @override
  String toSql(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
