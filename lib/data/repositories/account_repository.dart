import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../core/money/money.dart';
import '../market/instruments.dart';
import '../models/account.dart';
import '../models/holding.dart';
import '../models/order.dart';
import '../storage/key_value_store.dart';

/// Loads and saves the account (balance, holdings, orders) as one JSON
/// document, so a trade is persisted atomically.
class AccountRepository {
  AccountRepository(this._store);

  static const storageKey = 'account.v1';

  final KeyValueStore _store;
  final SerialWriter _writer = SerialWriter();

  /// Saved account, or a fresh one (₹10,00,000, no holdings) when nothing
  /// is saved or the data is corrupt. I/O failures are rethrown.
  Future<Account> load() async {
    final raw = await _store.read(storageKey);
    if (raw == null) return Account.initial();
    return parse(raw) ?? Account.initial();
  }

  Future<void> save(Account account) =>
      _writer.run(() => _store.write(storageKey, jsonEncode(account.toJson())));

  /// Parses saved JSON. An unreadable document or balance yields null (reset
  /// to defaults); individual bad holdings/orders are dropped.
  @visibleForTesting
  static Account? parse(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json case {
        'balance': final String balanceText,
        'holdings': final List<Object?> rawHoldings,
        'orders': final List<Object?> rawOrders,
      }) {
        final balance = Money.tryParse(balanceText);
        if (balance == null || balance < Decimal.zero) return null;
        final holdings = <String, Holding>{};
        for (final entry in rawHoldings) {
          final h = Holding.tryFromJson(entry);
          if (h != null && isKnownSymbol(h.symbol)) {
            holdings.putIfAbsent(h.symbol, () => h);
          }
        }
        final orders = rawOrders
            .map(Order.tryFromJson)
            .whereType<Order>()
            .toList();
        return Account(balance: balance, holdings: holdings, orders: orders);
      }
    } on FormatException {
      // Invalid JSON: fall through to null.
    }
    return null;
  }
}
