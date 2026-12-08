import 'dart:async';
import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../core/constants.dart';
import '../../core/money/money.dart';
import '../models/instrument.dart';
import '../models/quote.dart';
import 'instruments.dart';

/// Mock exchange feed: the single source of truth for prices.
///
/// Emits one [Quote] per tick on [ticks] (unthrottled) and always holds the
/// latest quote per symbol in [quoteFor] / [snapshot]. It lives for the whole
/// app session, independent of any screen; the UI only pauses it while the
/// app is in the background.
class MarketFeed {
  MarketFeed({
    List<Instrument> instruments = kInstruments,
    double ticksPerSecondPerStock = kTicksPerSecondPerStock,
    Random? random,
  }) : _random = random ?? Random(),
       _ticksPerSecondPerStock = ticksPerSecondPerStock,
       _symbols = [for (final i in instruments) i.symbol],
       _latest = {
         for (final i in instruments)
           i.symbol: Quote(
             symbol: i.symbol,
             ltp: i.basePrice,
             prevClose: i.basePrice,
           ),
       },
       _floors = {
         // Prices never fall below 20% of the previous close.
         for (final i in instruments)
           i.symbol: Money.roundToTick(
             i.basePrice * Decimal.parse('0.2'),
           ).clampMin(Money.tickSize),
       };

  /// Per-second volatility of each stock, as a fraction of price (~0.05%).
  static const double _volatilityPerSecond = 0.0005;

  /// Pull towards the previous close per tick, so prices wander but stay
  /// within a believable intraday range instead of drifting forever.
  static const double _meanReversion = 0.002;

  /// Timer heartbeat. Each beat emits however many ticks are due, so the
  /// configured rate holds even if a beat fires late.
  static const Duration _heartbeat = Duration(milliseconds: 10);

  final Random _random;
  final List<String> _symbols;
  final Map<String, Quote> _latest;
  final Map<String, Decimal> _floors;
  final StreamController<Quote> _ticks = StreamController.broadcast();

  double _ticksPerSecondPerStock;
  Timer? _timer;
  final Stopwatch _clock = Stopwatch();
  int _emittedSinceStart = 0;

  /// Every price tick, as it happens.
  Stream<Quote> get ticks => _ticks.stream;

  List<String> get symbols => List.unmodifiable(_symbols);

  /// Latest quotes for all symbols.
  Map<String, Quote> get snapshot => Map.unmodifiable(_latest);

  /// The latest quote right now (not throttled). Orders execute at this.
  Quote? quoteFor(String symbol) => _latest[symbol];

  bool get isRunning => _timer != null;

  double get ticksPerSecondPerStock => _ticksPerSecondPerStock;

  double get ticksPerSecond => _ticksPerSecondPerStock * _symbols.length;

  void start() {
    if (_timer != null || _ticks.isClosed) return;
    _clock
      ..reset()
      ..start();
    _emittedSinceStart = 0;
    _timer = Timer.periodic(_heartbeat, (_) => _emitDueTicks());
  }

  /// Stops ticking; [quoteFor] keeps returning the last prices.
  void pause() {
    _timer?.cancel();
    _timer = null;
    _clock.stop();
  }

  /// Restarts ticking from "now", with no burst of catch-up ticks.
  void resume() => start();

  void setTicksPerSecondPerStock(double value) {
    if (value <= 0) throw ArgumentError.value(value, 'value', 'must be > 0');
    _ticksPerSecondPerStock = value;
    if (isRunning) {
      pause();
      start();
    }
  }

  void dispose() {
    pause();
    _ticks.close();
  }

  void _emitDueTicks() {
    final due = (_clock.elapsedMicroseconds * ticksPerSecond / 1e6).floor();
    // Cap per beat so a long stall (debugger, slow frame) cannot flood the
    // UI; any backlog beyond the cap is dropped rather than queued.
    final count = min(due - _emittedSinceStart, max(1, ticksPerSecond ~/ 4));
    for (var i = 0; i < count; i++) {
      tick(_symbols[_random.nextInt(_symbols.length)]);
    }
    _emittedSinceStart = due;
  }

  /// Applies one random-walk step to [symbol] and emits it.
  @visibleForTesting
  Quote tick(String symbol) {
    final current = _latest[symbol]!;
    final next = current.withPrice(_nextPrice(current));
    _latest[symbol] = next;
    if (!_ticks.isClosed) _ticks.add(next);
    return next;
  }

  Decimal _nextPrice(Quote q) {
    // Doubles are used only to pick a random *number of ticks*; the price
    // itself stays an exact Decimal multiple of the tick size.
    final ltp = q.ltp.toDouble();
    final prev = q.prevClose.toDouble();
    final perTickVol = _volatilityPerSecond / sqrt(_ticksPerSecondPerStock);
    final drift = -_meanReversion * (ltp - prev) / prev;
    final move = ltp * (drift + perTickVol * _gaussian());
    var steps = (move / Money.tickSize.toDouble()).round();
    if (steps == 0) steps = _random.nextBool() ? 1 : -1;

    final next = q.ltp + Decimal.fromInt(steps) * Money.tickSize;
    final floor = _floors[q.symbol]!;
    return next < floor ? floor : next;
  }

  /// Standard normal sample (Box–Muller).
  double _gaussian() {
    final u1 = 1.0 - _random.nextDouble(); // (0, 1], avoids log(0)
    final u2 = _random.nextDouble();
    return sqrt(-2 * log(u1)) * cos(2 * pi * u2);
  }
}

extension on Decimal {
  Decimal clampMin(Decimal min) => this < min ? min : this;
}
