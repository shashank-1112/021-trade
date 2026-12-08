import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/utils/ids.dart';
import '../market/instruments.dart';
import '../models/watchlist.dart';
import '../storage/key_value_store.dart';

/// Loads and saves watchlists as JSON under one key.
class WatchlistRepository {
  WatchlistRepository(this._store);

  static const storageKey = 'watchlists.v1';
  static const defaultSymbols = ['RELIANCE', 'TCS', 'HDFCBANK', 'INFY', 'ITC'];

  final KeyValueStore _store;
  final SerialWriter _writer = SerialWriter();

  /// First-run state: one watchlist with a few large caps.
  static WatchlistsState defaults() => WatchlistsState(
    lists: [
      Watchlist(id: newId('wl'), name: 'My watchlist', symbols: defaultSymbols),
    ],
  );

  /// Returns saved watchlists, or [defaults] when nothing is saved or the
  /// saved data is corrupted. Storage I/O failures are rethrown so the UI
  /// can show an error with retry.
  Future<WatchlistsState> load() async {
    final raw = await _store.read(storageKey);
    if (raw == null) return defaults();
    return parse(raw) ?? defaults();
  }

  Future<void> save(WatchlistsState state) => _writer.run(
    () => _store.write(
      storageKey,
      jsonEncode({
        'selectedId': state.selectedId,
        'lists': [for (final w in state.lists) w.toJson()],
      }),
    ),
  );

  /// Parses saved JSON. Malformed entries, unknown symbols and duplicate ids
  /// are dropped; null if the document itself is unusable.
  @visibleForTesting
  static WatchlistsState? parse(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json case {'lists': final List<Object?> rawLists}) {
        final seenIds = <String>{};
        final lists = <Watchlist>[];
        for (final entry in rawLists) {
          final list = Watchlist.tryFromJson(entry);
          if (list == null || !seenIds.add(list.id)) continue;
          lists.add(
            Watchlist(
              id: list.id,
              name: list.name,
              symbols: list.symbols.where(isKnownSymbol).toList(),
            ),
          );
        }
        // Entries existed but none survived: treat the document as corrupt.
        if (lists.isEmpty && rawLists.isNotEmpty) return null;
        final selected = json['selectedId'];
        return WatchlistsState(
          lists: lists,
          selectedId: selected is String ? selected : null,
        );
      }
    } on FormatException {
      // Fall through to null: invalid JSON.
    }
    return null;
  }
}
