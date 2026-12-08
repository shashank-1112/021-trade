import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../core/money/money.dart';
import 'holding.dart';
import 'order.dart';

/// Wallet balance, holdings and order history.
///
/// Kept together in one immutable value (and one storage key) so a trade
/// updates all three atomically: there is no moment where the balance has
/// moved but the holding has not.
@immutable
class Account {
  Account({
    required this.balance,
    Map<String, Holding> holdings = const {},
    List<Order> orders = const [],
  }) : holdings = Map.unmodifiable(holdings),
       orders = List.unmodifiable(orders);

  factory Account.initial() => Account(balance: Money.initialBalance);

  /// Available cash in rupees.
  final Decimal balance;

  /// Open positions keyed by symbol.
  final Map<String, Holding> holdings;

  /// Executed orders, newest first.
  final List<Order> orders;

  int heldQuantity(String symbol) => holdings[symbol]?.quantity ?? 0;

  Map<String, Object> toJson() => {
    'balance': balance.toString(),
    'holdings': [for (final h in holdings.values) h.toJson()],
    'orders': [for (final o in orders) o.toJson()],
  };
}
