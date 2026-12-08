import 'package:decimal/decimal.dart';

import '../../../core/constants.dart';
import '../../../core/format/formatters.dart';
import '../../../core/money/money.dart';
import '../../../data/models/order.dart';

/// Result of parsing the quantity field: either a quantity or an error.
typedef QuantityResult = ({int? quantity, String? error});

final RegExp _digitsOnly = RegExp(r'^\d+$');

/// Parses user input into a whole, positive, bounded share quantity.
///
/// Rejects empty, fractional (`1.5`), negative (`-3`), zero, non-numeric
/// and absurdly large input, each with its own message.
QuantityResult parseQuantity(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return (quantity: null, error: 'Enter a quantity');
  if (text.startsWith('-')) {
    return (quantity: null, error: 'Quantity must be greater than zero');
  }
  if (text.contains('.') || text.contains(',')) {
    return (quantity: null, error: 'Quantity must be a whole number');
  }
  if (!_digitsOnly.hasMatch(text)) {
    return (quantity: null, error: 'Enter a valid number');
  }
  // BigInt first, so huge inputs are compared safely before narrowing to int.
  final value = BigInt.parse(text);
  if (value == BigInt.zero) {
    return (quantity: null, error: 'Quantity must be greater than zero');
  }
  if (value > BigInt.from(kMaxOrderQuantity)) {
    return (
      quantity: null,
      error: 'Maximum quantity per order is ${Fmt.quantity(kMaxOrderQuantity)}',
    );
  }
  return (quantity: value.toInt(), error: null);
}

/// Checks a parsed order against funds (buy) or holdings (sell).
/// Returns an error message, or null if the order can be placed.
String? validateOrder({
  required OrderSide side,
  required String symbol,
  required int quantity,
  required Decimal price,
  required Decimal balance,
  required int heldQuantity,
}) {
  if (quantity <= 0) return 'Quantity must be greater than zero';
  if (price <= Decimal.zero) return 'No valid price for $symbol';
  switch (side) {
    case OrderSide.buy:
      final value = Money.orderValue(quantity, price);
      if (value > balance) {
        // Say how to fix it, not just what is wrong.
        final affordable = (balance / price).floor();
        return affordable == BigInt.zero
            ? 'Insufficient funds: ${Fmt.inr(balance)} available is less '
                  'than one share at ${Fmt.inr(price)}'
            : 'Insufficient funds: you can buy up to '
                  '${Fmt.quantity(affordable.toInt())} at this price '
                  '(${Fmt.inr(balance)} available)';
      }
    case OrderSide.sell:
      if (heldQuantity == 0) return 'You do not hold any $symbol';
      if (quantity > heldQuantity) {
        return 'You can sell at most ${Fmt.quantity(heldQuantity)} $symbol';
      }
  }
  return null;
}
