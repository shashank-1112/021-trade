import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

/// A tradable stock in the mock universe.
@immutable
class Instrument {
  const Instrument(this.symbol, this.name, this._basePrice);

  final String symbol;
  final String name;
  final String _basePrice;

  /// Mock "previous close", which is also the feed's starting price.
  Decimal get basePrice => Decimal.parse(_basePrice);
}
