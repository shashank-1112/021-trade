import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/ids.dart';
import '../../data/models/account.dart';
import '../../data/models/holding.dart';
import '../../data/models/order.dart';
import '../../data/repositories/providers.dart';
import '../market/market_providers.dart';
import '../ticket/domain/trade_execution.dart';

/// Wallet, holdings and order history, persisted together.
final accountProvider = AsyncNotifierProvider<AccountNotifier, Account>(
  AccountNotifier.new,
);

class AccountNotifier extends AsyncNotifier<Account> {
  @override
  Future<Account> build() => ref.watch(accountRepositoryProvider).load();

  /// Executes a market order at the feed's latest price *right now* (not the
  /// throttled price on screen), then persists the new account.
  ///
  /// The state update is synchronous, so two orders can never interleave and
  /// spend the same balance. Throws [OrderRejected] on validation failure.
  Future<Order> placeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) async {
    final current = state.value;
    if (current == null) {
      throw const OrderRejected('Your account is still loading');
    }
    final quote = ref.read(marketFeedProvider).quoteFor(symbol);
    if (quote == null) throw OrderRejected('No live price for $symbol');

    final result = executeOrder(
      current,
      orderId: newId('ord'),
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: quote.ltp,
      timestamp: DateTime.now(),
    );
    state = AsyncData(result.account);

    try {
      await ref.read(accountRepositoryProvider).save(result.account);
    } catch (_) {
      // Undo only if no other change has happened since.
      if (ref.mounted && identical(state.value, result.account)) {
        state = AsyncData(current);
      }
      throw const OrderRejected('The order could not be saved. Try again.');
    }
    return result.order;
  }
}

/// Available cash; null while loading.
final balanceProvider = Provider<Decimal?>(
  (ref) => ref.watch(accountProvider.select((a) => a.value?.balance)),
);

/// Quantity held for one symbol (0 when none or still loading).
final heldQuantityProvider = Provider.family<int, String>(
  (ref, symbol) => ref.watch(
    accountProvider.select((a) => a.value?.heldQuantity(symbol) ?? 0),
  ),
);

/// Open positions; null while loading.
final holdingsMapProvider = Provider<Map<String, Holding>?>(
  (ref) => ref.watch(accountProvider.select((a) => a.value?.holdings)),
);
