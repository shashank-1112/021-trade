import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../data/market/market_feed.dart';
import '../../data/market/quote_batcher.dart';
import '../../data/models/quote.dart';

/// The app-wide feed. Created once, started immediately, never tied to a
/// screen, so prices are current whenever any screen is shown.
final marketFeedProvider = Provider<MarketFeed>((ref) {
  final feed = MarketFeed()..start();
  ref.onDispose(feed.dispose);
  return feed;
});

/// Latest quotes for every symbol, updated in ~100ms batches.
///
/// Widgets should not watch this directly; they watch [quoteProvider] for
/// one symbol (optionally `.select`-ing a single field), so a tick on TCS
/// never rebuilds the RELIANCE row.
final quotesProvider = NotifierProvider<QuotesNotifier, Map<String, Quote>>(
  QuotesNotifier.new,
);

class QuotesNotifier extends Notifier<Map<String, Quote>> {
  @override
  Map<String, Quote> build() {
    final feed = ref.watch(marketFeedProvider);
    final batcher = QuoteBatcher(feed.ticks, interval: kUiBatchInterval);
    final sub = batcher.batches.listen(
      (batch) => state = Map.unmodifiable({...state, ...batch}),
    );
    ref.onDispose(() {
      sub.cancel();
      batcher.dispose();
    });
    return feed.snapshot;
  }
}

/// The batched quote for one symbol. Rebuilds dependents only when that
/// symbol's quote actually changed (Quote has value equality).
final quoteProvider = Provider.family<Quote, String>(
  (ref, symbol) => ref.watch(quotesProvider.select((all) => all[symbol]!)),
);

enum FeedMode {
  normal(kTicksPerSecondPerStock, 'Normal'),
  stress(kStressTicksPerSecondPerStock, 'Stress');

  const FeedMode(this.ticksPerSecondPerStock, this.label);
  final double ticksPerSecondPerStock;
  final String label;
}

/// Debug toggle between normal and stress tick rates.
final feedModeProvider = NotifierProvider<FeedModeNotifier, FeedMode>(
  FeedModeNotifier.new,
);

class FeedModeNotifier extends Notifier<FeedMode> {
  @override
  FeedMode build() => FeedMode.normal;

  void set(FeedMode mode) {
    ref
        .read(marketFeedProvider)
        .setTicksPerSecondPerStock(mode.ticksPerSecondPerStock);
    state = mode;
  }

  void toggle() =>
      set(state == FeedMode.normal ? FeedMode.stress : FeedMode.normal);
}
