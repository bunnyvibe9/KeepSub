import 'package:intl/intl.dart';

int currencyDigits(String currency) =>
    NumberFormat.simpleCurrency(name: currency).decimalDigits!;
int currencyScale(String currency) => currencyDigits(currency) == 0 ? 1 : 100;

int? parseAmount(String input, String currency) {
  final value = input.trim();
  final digits = currencyDigits(currency);
  if (!RegExp(digits == 0 ? r'^\d+$' : r'^\d+(\.\d{1,2})?$').hasMatch(value)) {
    return null;
  }
  final parts = value.split('.');
  final whole = int.tryParse(parts.first);
  if (whole == null || whole > 9999999999) return null;
  final fraction = parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0;
  return whole * currencyScale(currency) + fraction;
}

String amountInput(int amountMinor, String currency) =>
    (amountMinor / currencyScale(currency)).toStringAsFixed(
      currencyDigits(currency),
    );

String formatMoney(int amountMinor, String currency) {
  final scale = currencyScale(currency);
  final symbol = switch (currency) {
    'THB' => '฿',
    'USD' => 'US\$',
    'SGD' => 'S\$',
    'AUD' => 'A\$',
    'CAD' => 'CA\$',
    _ => NumberFormat.simpleCurrency(name: currency).currencySymbol,
  };
  return NumberFormat.currency(
    locale: 'en',
    name: currency,
    symbol: symbol,
    decimalDigits: amountMinor % scale == 0 ? 0 : currencyDigits(currency),
  ).format(amountMinor / scale);
}

bool isValidWebsite(String value) {
  if (value.trim().isEmpty) return true;
  final uri = Uri.tryParse(value.trim());
  return uri != null &&
      (uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty;
}
