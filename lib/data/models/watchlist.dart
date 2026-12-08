import 'package:flutter/foundation.dart';

/// A named, ordered list of stock symbols.
@immutable
class Watchlist {
  Watchlist({
    required this.id,
    required this.name,
    List<String> symbols = const [],
  }) : symbols = List.unmodifiable(symbols);

  final String id;
  final String name;
  final List<String> symbols;

  bool contains(String symbol) => symbols.contains(symbol);

  Watchlist renamed(String newName) =>
      Watchlist(id: id, name: newName, symbols: symbols);

  /// Appends [symbol]; no-op if already present.
  Watchlist withSymbol(String symbol) => contains(symbol)
      ? this
      : Watchlist(id: id, name: name, symbols: [...symbols, symbol]);

  Watchlist withoutSymbol(String symbol) => Watchlist(
    id: id,
    name: name,
    symbols: symbols.where((s) => s != symbol).toList(),
  );

  /// Applies a drag-reorder using [ReorderableListView]'s index convention.
  Watchlist moved(int oldIndex, int newIndex) => Watchlist(
    id: id,
    name: name,
    symbols: reorderList(symbols, oldIndex, newIndex),
  );

  Map<String, Object> toJson() => {'id': id, 'name': name, 'symbols': symbols};

  static Watchlist? tryFromJson(Object? json) {
    if (json case {
      'id': final String id,
      'name': final String name,
      'symbols': final List<Object?> rawSymbols,
    }) {
      if (id.isEmpty || name.trim().isEmpty) return null;
      // Keep the first occurrence of each string symbol.
      final symbols = <String>{
        for (final s in rawSymbols)
          if (s is String) s,
      }.toList();
      return Watchlist(id: id, name: name.trim(), symbols: symbols);
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is Watchlist &&
      other.id == id &&
      other.name == name &&
      listEquals(other.symbols, symbols);

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(symbols));
}

/// Moves the item at [oldIndex] to [newIndex].
///
/// [ReorderableListView.onReorder] reports [newIndex] as a position in the
/// list *before* the item is removed, so when moving down the target shifts
/// by one. Out-of-range indices return the list unchanged.
List<T> reorderList<T>(List<T> items, int oldIndex, int newIndex) {
  if (oldIndex < 0 || oldIndex >= items.length) return List.of(items);
  if (newIndex < 0 || newIndex > items.length) return List.of(items);
  final target = newIndex > oldIndex ? newIndex - 1 : newIndex;
  final result = List.of(items);
  final item = result.removeAt(oldIndex);
  result.insert(target, item);
  return result;
}
