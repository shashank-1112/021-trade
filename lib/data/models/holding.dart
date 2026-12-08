import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../core/money/money.dart';

/// A position in one stock: quantity and weighted-average cost.
@immutable
class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.avgCost,
  });

  final String symbol;
  final int quantity;
  final Decimal avgCost;

  /// Cost basis: `quantity × avgCost`.
  Decimal get invested => Money.orderValue(quantity, avgCost);

  /// Position after buying [qty] more at [price] (average cost recomputed).
  Holding afterBuy(int qty, Decimal price) => Holding(
    symbol: symbol,
    quantity: quantity + qty,
    avgCost: Money.weightedAverage(
      heldQty: quantity,
      heldAvg: avgCost,
      addQty: qty,
      price: price,
    ),
  );

  /// Position after selling [qty]; null when nothing is left. Selling does
  /// not change the average cost of the remaining shares.
  Holding? afterSell(int qty) {
    if (qty > quantity) throw StateError('Cannot sell more than held');
    final left = quantity - qty;
    return left == 0
        ? null
        : Holding(symbol: symbol, quantity: left, avgCost: avgCost);
  }

  Map<String, Object> toJson() => {
    'symbol': symbol,
    'qty': quantity,
    'avgCost': avgCost.toString(),
  };

  static Holding? tryFromJson(Object? json) {
    if (json case {
      'symbol': final String symbol,
      'qty': final int qty,
      'avgCost': final String avgText,
    }) {
      final avg = Money.tryParse(avgText);
      if (avg == null || avg <= Decimal.zero || qty <= 0) return null;
      return Holding(symbol: symbol, quantity: qty, avgCost: avg);
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is Holding &&
      other.symbol == symbol &&
      other.quantity == quantity &&
      other.avgCost == avgCost;

  @override
  int get hashCode => Object.hash(symbol, quantity, avgCost);
}
