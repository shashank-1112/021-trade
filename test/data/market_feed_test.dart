import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade021/core/money/money.dart';
import 'package:trade021/data/market/market_feed.dart';
import 'package:trade021/data/market/quote_batcher.dart';
import 'package:trade021/data/models/instrument.dart';
import 'package:trade021/data/models/quote.dart';

void main() {
  test('every tick lands on the 0.05 grid with the right direction', () {
    final feed = MarketFeed(random: Random(42));
    var previous = feed.quoteFor('TCS')!;
    for (var i = 0; i < 2000; i++) {
      final q = feed.tick('TCS');
      expect(Money.roundToTick(q.ltp), q.ltp);
      expect(q.ltp != previous.ltp, isTrue); // every tick moves
      expect(
        q.direction,
        q.ltp > previous.ltp ? TickDirection.up : TickDirection.down,
      );
      expect(q.change, q.ltp - q.prevClose);
      previous = q;
    }
    feed.dispose();
  });

  test('price never falls below the floor', () {
    // A ₹0.10 stock sits right at the floor and keeps getting pushed down.
    final feed = MarketFeed(
      instruments: const [Instrument('PENNY', 'Penny', '0.10')],
      random: Random(7),
    );
    for (var i = 0; i < 5000; i++) {
      expect(feed.tick('PENNY').ltp >= Money.tickSize, isTrue);
    }
    feed.dispose();
  });

  test('batcher coalesces bursts into one batch of latest quotes', () async {
    final feed = MarketFeed(random: Random(1));
    final batcher = QuoteBatcher(
      feed.ticks,
      interval: const Duration(milliseconds: 20),
    );
    final first = batcher.batches.first;
    late Quote lastTcs;
    for (var i = 0; i < 50; i++) {
      lastTcs = feed.tick('TCS');
      feed.tick('ITC');
    }
    final batch = await first;
    expect(batch.keys.toSet(), {'TCS', 'ITC'});
    expect(batch['TCS'], lastTcs);
    expect(batch['TCS']!.ltp, feed.quoteFor('TCS')!.ltp);
    await batcher.dispose();
    feed.dispose();
  });

  test('pause stops ticking; resume restarts; rate is configurable', () {
    final feed = MarketFeed()..start();
    expect(feed.isRunning, isTrue);
    feed.pause();
    expect(feed.isRunning, isFalse);
    expect(feed.quoteFor('TCS')!.ltp, Decimal.parse('3168.45'));
    feed.setTicksPerSecondPerStock(8);
    expect(feed.ticksPerSecond, 80);
    feed.resume();
    expect(feed.isRunning, isTrue);
    expect(() => feed.setTicksPerSecondPerStock(0), throwsArgumentError);
    feed.dispose();
  });
}
