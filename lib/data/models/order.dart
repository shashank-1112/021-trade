import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../core/money/money.dart';

enum OrderSide {
  buy,
  sell;

  String get label => this == buy ? 'Buy' : 'Sell';

  static OrderSide? tryParse(String value) =>
      values.where((s) => s.name == value).firstOrNull;
}

/// An executed (filled) order. Mock orders fill instantly at the LTP.
@immutable
class Order {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.value,
    required this.timestamp,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  /// Execution price (LTP at the moment of submission).
  final Decimal price;

  /// `quantity × price`.
  final Decimal value;
  final DateTime timestamp;

  Map<String, Object> toJson() => {
    'id': id,
    'symbol': symbol,
    'side': side.name,
    'qty': quantity,
    'price': price.toString(),
    'value': value.toString(),
    'ts': timestamp.toUtc().toIso8601String(),
  };

  /// Returns null for any malformed entry instead of throwing.
  static Order? tryFromJson(Object? json) {
    if (json case {
      'id': final String id,
      'symbol': final String symbol,
      'side': final String sideName,
      'qty': final int qty,
      'price': final String priceText,
      'value': final String valueText,
      'ts': final String ts,
    }) {
      final side = OrderSide.tryParse(sideName);
      final price = Money.tryParse(priceText);
      final value = Money.tryParse(valueText);
      final timestamp = DateTime.tryParse(ts);
      if (side == null || price == null || value == null || timestamp == null) {
        return null;
      }
      if (qty <= 0 || price <= Decimal.zero) return null;
      return Order(
        id: id,
        symbol: symbol,
        side: side,
        quantity: qty,
        price: price,
        value: value,
        timestamp: timestamp,
      );
    }
    return null;
  }
}
