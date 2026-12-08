import 'package:decimal/decimal.dart';

import '../constants.dart';

/// Money helpers. All amounts are [Decimal] (never `double`) and are persisted
/// as strings, so rupees and paise stay exact.
abstract final class Money {
  static final Decimal tickSize = Decimal.parse(kTickSize);
  static final Decimal initialBalance = Decimal.parse(kInitialBalance);
  static final Decimal _hundred = Decimal.fromInt(100);

  /// Scale used for stored average costs (4 dp, half-up). Brokers display
  /// 2 dp; the extra digits keep repeated averaging from drifting.
  static const int avgCostScale = 4;

  static Decimal? tryParse(Object? value) =>
      value is String ? Decimal.tryParse(value) : null;

  /// Exact division rounded half-up to [scale] decimal places.
  static Decimal divide(Decimal a, Decimal b, {required int scale}) {
    if (b == Decimal.zero) {
      throw ArgumentError.value(b, 'b', 'Division by zero');
    }
    return (a / b)
        .toDecimal(scaleOnInfinitePrecision: scale, toBigInt: (r) => r.round())
        .round(scale: scale);
  }

  /// Rounds a price to the nearest multiple of [tick] (default ₹0.05).
  static Decimal roundToTick(Decimal price, [Decimal? tick]) {
    final t = tick ?? tickSize;
    final ticks = (price / t).round();
    return Decimal.fromBigInt(ticks) * t;
  }

  /// `qty × price`, exact.
  static Decimal orderValue(int quantity, Decimal price) =>
      Decimal.fromInt(quantity) * price;

  /// Percentage `part / base × 100`, rounded to 2 dp. Zero when base is zero.
  static Decimal percentOf(Decimal part, Decimal base) {
    if (base == Decimal.zero) return Decimal.zero;
    return divide(part * _hundred, base, scale: 2);
  }

  /// Weighted average cost after buying [addQty] more at [price]:
  /// `(heldQty × heldAvg + addQty × price) / (heldQty + addQty)`.
  static Decimal weightedAverage({
    required int heldQty,
    required Decimal heldAvg,
    required int addQty,
    required Decimal price,
  }) {
    final totalQty = heldQty + addQty;
    if (addQty <= 0 || totalQty <= 0) {
      throw ArgumentError('Quantities must be positive');
    }
    final totalCost = orderValue(heldQty, heldAvg) + orderValue(addQty, price);
    return divide(totalCost, Decimal.fromInt(totalQty), scale: avgCostScale);
  }
}
