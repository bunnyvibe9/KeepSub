import 'dart:math' as math;
import '../../features/subscriptions/domain/subscription_values.dart';

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime addCalendarMonths(DateTime date, int months, {int? anchorDay}) {
  if (months < 1) {
    throw ArgumentError.value(months, 'months', 'Must be positive');
  }
  final day = anchorDay ?? date.day;
  if (day < 1 || day > 31) throw ArgumentError.value(day, 'anchorDay');
  final month = DateTime(date.year, date.month + months);
  final lastDay = DateTime(month.year, month.month + 1, 0).day;
  return DateTime(month.year, month.month, math.min(day, lastDay));
}

DateTime nextPaymentDate(
  DateTime date,
  BillingCycle cycle, {
  int interval = 1,
  int? anchorDay,
}) => addCalendarMonths(date, cycle.months(interval), anchorDay: anchorDay);

double approximateMonthlyMinor(
  int amountMinor,
  BillingCycle cycle,
  int interval,
) {
  final months = cycle.months(interval);
  if (months < 1) throw ArgumentError.value(interval, 'interval');
  return amountMinor / months;
}

String relativeDate(DateTime date, DateTime today) {
  final days = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  return switch (days) {
    0 => 'Today',
    1 => 'Tomorrow',
    < 0 => '${-days} days ago',
    _ => 'in $days days',
  };
}
