import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../core/money/money.dart';

/// Direction of the most recent tick, used for the green/red flash.
enum TickDirection { up, down, flat }

/// Latest price snapshot for one stock. Immutable; a new instance per tick.
@immutable
class Quote {
  Quote({
    required this.symbol,
    required this.ltp,
    required this.prevClose,
    this.direction = TickDirection.flat,
  }) : change = ltp - prevClose,
       changePct = Money.percentOf(ltp - prevClose, prevClose);

  final String symbol;

  /// Last traded price.
  final Decimal ltp;
  final Decimal prevClose;
  final TickDirection direction;

  /// `ltp - prevClose`, exact.
  final Decimal change;

  /// Change versus previous close, in percent (2 dp).
  final Decimal changePct;

  Quote withPrice(Decimal newLtp) => Quote(
    symbol: symbol,
    ltp: newLtp,
    prevClose: prevClose,
    direction: newLtp > ltp
        ? TickDirection.up
        : newLtp < ltp
        ? TickDirection.down
        : TickDirection.flat,
  );

  @override
  bool operator ==(Object other) =>
      other is Quote &&
      other.symbol == symbol &&
      other.ltp == ltp &&
      other.prevClose == prevClose &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(symbol, ltp, prevClose, direction);

  @override
  String toString() => 'Quote($symbol $ltp ${direction.name})';
}
