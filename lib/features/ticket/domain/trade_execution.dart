import 'package:decimal/decimal.dart';

import '../../../core/constants.dart';
import '../../../core/money/money.dart';
import '../../../data/models/account.dart';
import '../../../data/models/holding.dart';
import '../../../data/models/order.dart';
import 'order_validation.dart';

/// Thrown when an order cannot be executed; [message] is user-facing.
class OrderRejected implements Exception {
  const OrderRejected(this.message);
  final String message;

  @override
  String toString() => 'OrderRejected: $message';
}

typedef TradeResult = ({Account account, Order order});

/// Applies a market order filled at [price] to [account] and returns the new
/// account plus the order record. Pure: no I/O, no clock, no randomness.
///
/// Buy: deducts `qty × price`, creates the holding or re-averages its cost.
/// Sell: credits `qty × price`, reduces the holding (removed at zero).
TradeResult executeOrder(
  Account account, {
  required String orderId,
  required String symbol,
  required OrderSide side,
  required int quantity,
  required Decimal price,
  required DateTime timestamp,
}) {
  final error = validateOrder(
    side: side,
    symbol: symbol,
    quantity: quantity,
    price: price,
    balance: account.balance,
    heldQuantity: account.heldQuantity(symbol),
  );
  if (error != null) throw OrderRejected(error);

  final value = Money.orderValue(quantity, price);
  final holdings = Map.of(account.holdings);
  final existing = holdings[symbol];
  final Decimal balance;

  switch (side) {
    case OrderSide.buy:
      balance = account.balance - value;
      holdings[symbol] =
          existing?.afterBuy(quantity, price) ??
          Holding(symbol: symbol, quantity: quantity, avgCost: price);
    case OrderSide.sell:
      balance = account.balance + value;
      final remaining = existing!.afterSell(quantity);
      if (remaining == null) {
        holdings.remove(symbol);
      } else {
        holdings[symbol] = remaining;
      }
  }

  final order = Order(
    id: orderId,
    symbol: symbol,
    side: side,
    quantity: quantity,
    price: price,
    value: value,
    timestamp: timestamp,
  );
  return (
    account: Account(
      balance: balance,
      holdings: holdings,
      orders: [order, ...account.orders].take(kMaxStoredOrders).toList(),
    ),
    order: order,
  );
}
