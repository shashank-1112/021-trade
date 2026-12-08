import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';

/// Display formatting for money, prices, percentages and quantities.
///
/// Decimals are never converted to `double`: the value is rounded to 2 dp as
/// a Decimal, and only the integer part is grouped with intl's Indian pattern
/// (`12,34,567`).
abstract final class Fmt {
  static final NumberFormat _indianGrouping = NumberFormat('#,##,##0', 'en_IN');
  static final DateFormat _dateTime = DateFormat('d MMM yyyy, HH:mm:ss');
  static final DateFormat _time = DateFormat('HH:mm:ss');

  /// `₹10,00,000.00`; negatives as `-₹1,234.50`.
  static String inr(Decimal value) => _format(value, symbol: '₹');

  /// `+₹1,234.50` / `-₹1,234.50` / `₹0.00`.
  static String signedInr(Decimal value) =>
      _format(value, symbol: '₹', forceSign: true);

  /// Price without a currency symbol: `1,234.50`.
  static String price(Decimal value) => _format(value);

  /// `+12.35` / `-12.35` / `0.00`.
  static String signed(Decimal value) => _format(value, forceSign: true);

  /// `+0.52%` / `-1.20%` / `0.00%`.
  static String percent(Decimal value) => '${signed(value)}%';

  /// Quantity with Indian grouping: `1,00,000`.
  static String quantity(int value) =>
      value < 0 ? '-${_group(-value)}' : _group(value);

  static String dateTime(DateTime value) => _dateTime.format(value.toLocal());

  static String time(DateTime value) => _time.format(value.toLocal());

  static String _format(
    Decimal value, {
    String symbol = '',
    bool forceSign = false,
  }) {
    final rounded = value.round(scale: 2);
    final sign = rounded < Decimal.zero
        ? '-'
        : (forceSign && rounded > Decimal.zero ? '+' : '');
    final fixed = rounded.abs().toStringAsFixed(2);
    final dot = fixed.indexOf('.');
    final whole = BigInt.parse(fixed.substring(0, dot));
    return '$sign$symbol${_groupBig(whole)}${fixed.substring(dot)}';
  }

  static String _group(int value) => _indianGrouping.format(value);

  /// Uses intl for every realistic amount; values beyond the exact-int range
  /// (only possible with absurd inputs) are grouped by hand.
  static String _groupBig(BigInt value) {
    if (value.isValidInt && value < BigInt.from(9007199254740991)) {
      return _group(value.toInt());
    }
    final digits = value.toString();
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return [...parts, last3].join(',');
  }
}
