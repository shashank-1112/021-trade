import 'dart:async';

import '../models/quote.dart';

/// Throttles a raw tick stream into batches for the UI.
///
/// Ticks are collected per symbol (only the newest one is kept) and flushed
/// at most once per [interval]. At 80+ ticks/s this turns into at most ~10
/// state updates per second, each containing only the symbols that changed.
class QuoteBatcher {
  QuoteBatcher(Stream<Quote> source, {required this.interval}) {
    _subscription = source.listen(_onTick);
  }

  final Duration interval;
  final StreamController<Map<String, Quote>> _out =
      StreamController.broadcast();
  late final StreamSubscription<Quote> _subscription;
  final Map<String, Quote> _pending = {};
  Timer? _flushTimer;

  Stream<Map<String, Quote>> get batches => _out.stream;

  void _onTick(Quote quote) {
    _pending[quote.symbol] = quote;
    // Trailing throttle: the first tick of a window schedules one flush.
    _flushTimer ??= Timer(interval, _flush);
  }

  void _flush() {
    _flushTimer = null;
    if (_pending.isEmpty || _out.isClosed) return;
    final batch = Map<String, Quote>.unmodifiable(_pending);
    _pending.clear();
    _out.add(batch);
  }

  Future<void> dispose() async {
    _flushTimer?.cancel();
    await _subscription.cancel();
    await _out.close();
  }
}
