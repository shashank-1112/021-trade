import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../../data/models/holding.dart';
import '../../../data/models/quote.dart';

enum HoldingsSort {
  pnl('P&L'),
  symbol('Symbol'),
  value('Current value');

  const HoldingsSort(this.label);
  final String label;
}

/// One holding valued at the live price.
@immutable
class HoldingRow {
  HoldingRow({
    required this.symbol,
    required this.quantity,
    required this.avgCost,
    required this.ltp,
  }) : invested = Money.orderValue(quantity, avgCost),
       currentValue = Money.orderValue(quantity, ltp) {
    pnl = currentValue - invested;
    pnlPct = Money.percentOf(pnl, invested);
  }

  final String symbol;
  final int quantity;
  final Decimal avgCost;
  final Decimal ltp;
  final Decimal invested;
  final Decimal currentValue;
  late final Decimal pnl;
  late final Decimal pnlPct;

  @override
  bool operator ==(Object other) =>
      other is HoldingRow &&
      other.symbol == symbol &&
      other.quantity == quantity &&
      other.avgCost == avgCost &&
      other.ltp == ltp;

  @override
  int get hashCode => Object.hash(symbol, quantity, avgCost, ltp);
}

/// Portfolio totals. Built from the same rows that are displayed, so it
/// always equals their sum.
@immutable
class HoldingsSummary {
  HoldingsSummary({required this.invested, required this.currentValue})
    : pnl = currentValue - invested,
      pnlPct = Money.percentOf(currentValue - invested, invested);

  final Decimal invested;
  final Decimal currentValue;
  final Decimal pnl;
  final Decimal pnlPct;

  @override
  bool operator ==(Object other) =>
      other is HoldingsSummary &&
      other.invested == invested &&
      other.currentValue == currentValue;

  @override
  int get hashCode => Object.hash(invested, currentValue);
}

/// Display order of symbols, compared by content (a plain List compares by
/// identity), so the list only rebuilds when the order really changes.
@immutable
class SymbolOrder {
  SymbolOrder(List<String> symbols) : symbols = List.unmodifiable(symbols);

  final List<String> symbols;

  @override
  bool operator ==(Object other) =>
      other is SymbolOrder && listEquals(other.symbols, symbols);

  @override
  int get hashCode => Object.hashAll(symbols);
}

/// A consistent snapshot of the portfolio at one set of prices.
@immutable
class HoldingsView {
  HoldingsView._(this.rows, this.summary)
    : order = SymbolOrder([for (final r in rows) r.symbol]),
      _bySymbol = {for (final r in rows) r.symbol: r};

  /// Rows in display order.
  final List<HoldingRow> rows;
  final HoldingsSummary summary;
  final SymbolOrder order;
  final Map<String, HoldingRow> _bySymbol;

  HoldingRow? rowFor(String symbol) => _bySymbol[symbol];

  bool get isEmpty => rows.isEmpty;
}

/// Values every holding at its live price, sorts, and totals.
///
/// A holding without a quote (should not happen) is valued at its average
/// cost, i.e. zero P&L, rather than being hidden.
HoldingsView buildHoldingsView(
  Iterable<Holding> holdings,
  Map<String, Quote> quotes,
  HoldingsSort sort,
) {
  final rows = [
    for (final h in holdings)
      HoldingRow(
        symbol: h.symbol,
        quantity: h.quantity,
        avgCost: h.avgCost,
        ltp: quotes[h.symbol]?.ltp ?? h.avgCost,
      ),
  ];

  // Ties fall back to symbol so the order is stable between ticks.
  int bySymbol(HoldingRow a, HoldingRow b) => a.symbol.compareTo(b.symbol);
  rows.sort(switch (sort) {
    HoldingsSort.pnl => (a, b) {
      final c = b.pnl.compareTo(a.pnl);
      return c != 0 ? c : bySymbol(a, b);
    },
    HoldingsSort.value => (a, b) {
      final c = b.currentValue.compareTo(a.currentValue);
      return c != 0 ? c : bySymbol(a, b);
    },
    HoldingsSort.symbol => bySymbol,
  });

  var invested = Decimal.zero;
  var current = Decimal.zero;
  for (final r in rows) {
    invested += r.invested;
    current += r.currentValue;
  }
  return HoldingsView._(
    List.unmodifiable(rows),
    HoldingsSummary(invested: invested, currentValue: current),
  );
}
