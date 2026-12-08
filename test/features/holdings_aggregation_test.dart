import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade021/data/models/holding.dart';
import 'package:trade021/data/models/quote.dart';
import 'package:trade021/features/holdings/domain/holdings_aggregation.dart';

Decimal d(String s) => Decimal.parse(s);

Holding h(String symbol, int qty, String avg) =>
    Holding(symbol: symbol, quantity: qty, avgCost: d(avg));

Quote q(String symbol, String ltp) =>
    Quote(symbol: symbol, ltp: d(ltp), prevClose: d(ltp));

void main() {
  final holdings = [
    h('TCS', 2, '3000'), // invested 6000
    h('ITC', 100, '400'), // invested 40000
    h('SBIN', 10, '1000'), // invested 10000
  ];

  test('rows value each holding at its LTP', () {
    final view = buildHoldingsView(holdings, {
      'TCS': q('TCS', '3150.50'),
      'ITC': q('ITC', '390.25'),
      'SBIN': q('SBIN', '1000'),
    }, HoldingsSort.symbol);
    final tcs = view.rowFor('TCS')!;
    expect(tcs.currentValue, d('6301.00'));
    expect(tcs.pnl, d('301.00'));
    expect(tcs.pnlPct, d('5.02'));
    final itc = view.rowFor('ITC')!;
    expect(itc.pnl, d('-975.00'));
    expect(itc.pnlPct, d('-2.44'));
  });

  test('summary equals the sum of rows', () {
    final view = buildHoldingsView(holdings, {
      'TCS': q('TCS', '3150.50'),
      'ITC': q('ITC', '390.25'),
      'SBIN': q('SBIN', '1003.35'),
    }, HoldingsSort.pnl);
    final sumInvested = view.rows.fold(Decimal.zero, (s, r) => s + r.invested);
    final sumValue = view.rows.fold(Decimal.zero, (s, r) => s + r.currentValue);
    final sumPnl = view.rows.fold(Decimal.zero, (s, r) => s + r.pnl);
    expect(view.summary.invested, sumInvested);
    expect(view.summary.currentValue, sumValue);
    expect(view.summary.pnl, sumPnl);
    expect(view.summary.invested, d('56000'));
    expect(view.summary.pnl, d('-640.50')); // 301 − 975 + 33.50
    expect(view.summary.pnlPct, d('-1.14'));
  });

  test('sorts by P&L desc, symbol asc, or current value desc', () {
    final quotes = {
      'TCS': q('TCS', '3100'), // +200, value 6200
      'ITC': q('ITC', '401'), // +100, value 40100
      'SBIN': q('SBIN', '990'), // −100, value 9900
    };
    expect(
      buildHoldingsView(holdings, quotes, HoldingsSort.pnl).order.symbols,
      ['TCS', 'ITC', 'SBIN'],
    );
    expect(
      buildHoldingsView(holdings, quotes, HoldingsSort.symbol).order.symbols,
      ['ITC', 'SBIN', 'TCS'],
    );
    expect(
      buildHoldingsView(holdings, quotes, HoldingsSort.value).order.symbols,
      ['ITC', 'SBIN', 'TCS'],
    );
  });

  test('a row crossing from loss to gain re-sorts', () {
    final before = buildHoldingsView(holdings, {
      'TCS': q('TCS', '3100'), // +200
      'ITC': q('ITC', '399'), // −100
      'SBIN': q('SBIN', '1000'), // 0
    }, HoldingsSort.pnl);
    expect(before.order.symbols, ['TCS', 'SBIN', 'ITC']);

    final after = buildHoldingsView(holdings, {
      'TCS': q('TCS', '3100'), // +200
      'ITC': q('ITC', '403'), // +300
      'SBIN': q('SBIN', '1000'), // 0
    }, HoldingsSort.pnl);
    expect(after.order.symbols, ['ITC', 'TCS', 'SBIN']);
    expect(after.order == before.order, isFalse);
  });

  test('equal order compares equal, so the list does not rebuild', () {
    final quotes = {
      'TCS': q('TCS', '3100'),
      'ITC': q('ITC', '401'),
      'SBIN': q('SBIN', '990'),
    };
    final a = buildHoldingsView(holdings, quotes, HoldingsSort.pnl);
    final b = buildHoldingsView(holdings, {
      ...quotes,
      'TCS': q('TCS', '3100.05'),
    }, HoldingsSort.pnl);
    expect(a.order, b.order);
    expect(a.rowFor('ITC'), b.rowFor('ITC')); // unchanged row is equal
    expect(a.rowFor('TCS') == b.rowFor('TCS'), isFalse);
  });

  test('missing quote values the holding at cost; empty input is empty', () {
    final view = buildHoldingsView([h('LT', 1, '4000')], {}, HoldingsSort.pnl);
    expect(view.rowFor('LT')!.pnl, Decimal.zero);
    final empty = buildHoldingsView([], {}, HoldingsSort.pnl);
    expect(empty.isEmpty, isTrue);
    expect(empty.summary.pnl, Decimal.zero);
    expect(empty.summary.pnlPct, Decimal.zero);
  });
}
