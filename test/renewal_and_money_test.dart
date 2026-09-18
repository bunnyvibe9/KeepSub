import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/core/database/date_converter.dart';
import 'package:subtrack/core/utils/money.dart';
import 'package:subtrack/core/utils/renewal_dates.dart';
import 'package:subtrack/features/subscriptions/domain/subscription_values.dart';

void main() {
  test('monthly payments use calendar months', () {
    expect(
      nextPaymentDate(DateTime(2026, 9, 20), BillingCycle.monthly),
      DateTime(2026, 10, 20),
    );
    expect(
      nextPaymentDate(DateTime(2026, 12, 20), BillingCycle.monthly),
      DateTime(2027, 1, 20),
    );
  });
  test('yearly payments use calendar years', () {
    expect(
      nextPaymentDate(DateTime(2026, 9, 20), BillingCycle.yearly),
      DateTime(2027, 9, 20),
    );
  });
  test('custom interval crosses year boundaries', () {
    expect(
      nextPaymentDate(DateTime(2026, 11, 30), BillingCycle.custom, interval: 3),
      DateTime(2027, 2, 28),
    );
    expect(
      () => nextPaymentDate(DateTime(2026), BillingCycle.custom, interval: 0),
      throwsArgumentError,
    );
  });
  test('Jan 31 clamps to February and retains its anchor in March', () {
    final february = nextPaymentDate(
      DateTime(2026, 1, 31),
      BillingCycle.monthly,
    );
    expect(february, DateTime(2026, 2, 28));
    expect(
      nextPaymentDate(february, BillingCycle.monthly, anchorDay: 31),
      DateTime(2026, 3, 31),
    );
  });
  test('leap-year dates clamp and return on the next leap year', () {
    expect(addCalendarMonths(DateTime(2024, 1, 31), 1), DateTime(2024, 2, 29));
    var anniversary = DateTime(2024, 2, 29);
    for (var i = 0; i < 4; i++) {
      anniversary = nextPaymentDate(
        anniversary,
        BillingCycle.yearly,
        anchorDay: 29,
      );
    }
    expect(anniversary, DateTime(2028, 2, 29));
    expect(
      nextPaymentDate(DateTime(2096, 2, 29), BillingCycle.custom, interval: 48),
      DateTime(2100, 2, 28),
    );
  });
  test('monthly normalization remains a helper, not an actual due total', () {
    expect(approximateMonthlyMinor(120000, BillingCycle.yearly, 1), 10000);
    expect(approximateMonthlyMinor(900, BillingCycle.custom, 3), 300);
  });
  test('currency parsing is exact and rejects invalid prices', () {
    expect(parseAmount('700.25', 'THB'), 70025);
    expect(parseAmount('0', 'THB'), 0);
    expect(parseAmount('1.2', 'USD'), 120);
    expect(parseAmount('700', 'JPY'), 700);
    for (final invalid in [
      '',
      '-1',
      'NaN',
      'Infinity',
      '1e3',
      '1.234',
      '1,000',
      '99999999999999999999',
    ]) {
      expect(parseAmount(invalid, 'THB'), isNull, reason: invalid);
    }
    expect(parseAmount('1.5', 'JPY'), isNull);
    expect(formatMoney(70000, 'THB'), '฿700');
    expect(formatMoney(70025, 'THB'), '฿700.25');
  });
  test('websites accept only public http/https URL shapes', () {
    expect(isValidWebsite('https://example.com/billing'), isTrue);
    expect(isValidWebsite(''), isTrue);
    for (final invalid in [
      'javascript:alert(1)',
      'file:///etc/passwd',
      'example.com',
      'https://',
      'https://user:password@example.com',
    ]) {
      expect(isValidWebsite(invalid), isFalse);
    }
  });
  test('renewal dates persist as calendar dates independently of offsets', () {
    const converter = DateOnlyConverter();
    expect(converter.toSql(DateTime(2026, 1, 31, 18)), '2026-01-31');
    expect(converter.fromSql('2026-01-31'), DateTime(2026, 1, 31));
  });
}
