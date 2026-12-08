import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../account/account_providers.dart';
import '../market/market_providers.dart';
import 'domain/holdings_aggregation.dart';

final holdingsSortProvider =
    NotifierProvider<HoldingsSortNotifier, HoldingsSort>(
      HoldingsSortNotifier.new,
    );

class HoldingsSortNotifier extends Notifier<HoldingsSort> {
  @override
  HoldingsSort build() => HoldingsSort.pnl;

  void set(HoldingsSort sort) => state = sort;
}

/// The whole portfolio valued at the latest batched prices; null while the
/// account loads. Rows, order and summary all come from this one snapshot.
final holdingsViewProvider = Provider<HoldingsView?>((ref) {
  final holdings = ref.watch(holdingsMapProvider);
  if (holdings == null) return null;
  return buildHoldingsView(
    holdings.values,
    ref.watch(quotesProvider),
    ref.watch(holdingsSortProvider),
  );
});

/// Display order only: changes when a sort or a price move reorders rows.
final holdingsOrderProvider = Provider<SymbolOrder?>(
  (ref) => ref.watch(holdingsViewProvider.select((v) => v?.order)),
);

/// One row; rebuilds its widget only when that row's numbers change.
final holdingRowProvider = Provider.family<HoldingRow?, String>(
  (ref, symbol) =>
      ref.watch(holdingsViewProvider.select((v) => v?.rowFor(symbol))),
);

final holdingsSummaryProvider = Provider<HoldingsSummary?>(
  (ref) => ref.watch(holdingsViewProvider.select((v) => v?.summary)),
);
