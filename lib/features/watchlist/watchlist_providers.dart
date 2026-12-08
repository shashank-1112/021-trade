import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/utils/ids.dart';
import '../../data/market/instruments.dart';
import '../../data/models/watchlist.dart';
import '../../data/repositories/providers.dart';

/// Returns an error message for an invalid watchlist name, or null.
/// Names are trimmed, required, length-limited and unique (case-insensitive).
String? validateWatchlistName(
  String raw,
  Iterable<Watchlist> existing, {
  String? exceptId,
}) {
  final name = raw.trim();
  if (name.isEmpty) return 'Enter a name';
  if (name.length > kMaxWatchlistNameLength) {
    return 'Use at most $kMaxWatchlistNameLength characters';
  }
  final taken = existing.any(
    (w) => w.id != exceptId && w.name.toLowerCase() == name.toLowerCase(),
  );
  return taken ? 'A watchlist with this name exists' : null;
}

final watchlistsProvider =
    AsyncNotifierProvider<WatchlistsNotifier, WatchlistsState>(
      WatchlistsNotifier.new,
    );

/// Owns all watchlists. Every change updates state synchronously (the UI,
/// e.g. Dismissible, needs that) and then persists in the background.
class WatchlistsNotifier extends AsyncNotifier<WatchlistsState> {
  @override
  Future<WatchlistsState> build() =>
      ref.watch(watchlistRepositoryProvider).load();

  /// Creates and selects a new list. Returns an error message or null.
  String? create(String name) {
    final current = state.value;
    if (current == null) return 'Watchlists are still loading';
    final error = validateWatchlistName(name, current.lists);
    if (error != null) return error;
    _commit((s) => s.added(Watchlist(id: newId('wl'), name: name.trim())));
    return null;
  }

  /// Renames a list. Returns an error message or null.
  String? rename(String id, String name) {
    final current = state.value;
    if (current == null) return 'Watchlists are still loading';
    final error = validateWatchlistName(name, current.lists, exceptId: id);
    if (error != null) return error;
    _commit((s) => s.updated(id, (w) => w.renamed(name.trim())));
    return null;
  }

  void delete(String id) => _commit((s) => s.removed(id));

  void select(String id) => _commit((s) => s.select(id));

  void addSymbol(String id, String symbol) {
    if (!isKnownSymbol(symbol)) return;
    _commit((s) => s.updated(id, (w) => w.withSymbol(symbol)));
  }

  void removeSymbol(String id, String symbol) =>
      _commit((s) => s.updated(id, (w) => w.withoutSymbol(symbol)));

  void toggleSymbol(String id, String symbol) {
    final list = state.value?.byId(id);
    if (list == null) return;
    list.contains(symbol) ? removeSymbol(id, symbol) : addSymbol(id, symbol);
  }

  /// Puts [symbol] back at [index] (used by "Undo" after a swipe-remove).
  void restoreSymbol(String id, String symbol, int index) => _commit(
    (s) => s.updated(id, (w) {
      if (w.contains(symbol)) return w;
      final symbols = [...w.symbols]
        ..insert(index.clamp(0, w.symbols.length), symbol);
      return Watchlist(id: w.id, name: w.name, symbols: symbols);
    }),
  );

  void reorder(String id, int oldIndex, int newIndex) =>
      _commit((s) => s.updated(id, (w) => w.moved(oldIndex, newIndex)));

  void _commit(WatchlistsState Function(WatchlistsState) change) {
    final current = state.value;
    if (current == null) return;
    final next = change(current);
    if (identical(next, current)) return;
    state = AsyncData(next);
    unawaited(
      ref
          .read(watchlistRepositoryProvider)
          .save(next)
          .catchError((Object e) => debugPrint('Saving watchlists failed: $e')),
    );
  }
}
