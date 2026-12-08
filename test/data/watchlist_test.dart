import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade021/data/models/watchlist.dart';
import 'package:trade021/data/repositories/providers.dart';
import 'package:trade021/data/repositories/watchlist_repository.dart';
import 'package:trade021/data/storage/key_value_store.dart';
import 'package:trade021/features/watchlist/watchlist_providers.dart';

void main() {
  group('reorderList (ReorderableListView convention)', () {
    final items = ['A', 'B', 'C', 'D'];

    test('moving down: newIndex counts the slot before removal', () {
      // Dragging A below C reports newIndex 3.
      expect(reorderList(items, 0, 3), ['B', 'C', 'A', 'D']);
      // Dragging to the very end reports newIndex == length.
      expect(reorderList(items, 1, 4), ['A', 'C', 'D', 'B']);
    });

    test('moving up', () {
      expect(reorderList(items, 3, 0), ['D', 'A', 'B', 'C']);
      expect(reorderList(items, 2, 1), ['A', 'C', 'B', 'D']);
    });

    test('no-op and out-of-range moves leave the order unchanged', () {
      expect(reorderList(items, 1, 1), items);
      expect(reorderList(items, 1, 2), items); // just below itself
      expect(reorderList(items, -1, 2), items);
      expect(reorderList(items, 0, 9), items);
      expect(items, ['A', 'B', 'C', 'D']); // input not mutated
    });
  });

  group('Watchlist', () {
    final list = Watchlist(id: 'w', name: 'Main', symbols: ['TCS', 'ITC']);

    test('add is idempotent; remove drops only that symbol', () {
      expect(list.withSymbol('SBIN').symbols, ['TCS', 'ITC', 'SBIN']);
      expect(identical(list.withSymbol('TCS'), list), isTrue);
      expect(list.withoutSymbol('TCS').symbols, ['ITC']);
      expect(list.withoutSymbol('LT').symbols, ['TCS', 'ITC']);
    });

    test('symbols are unmodifiable', () {
      expect(() => list.symbols.add('LT'), throwsUnsupportedError);
    });
  });

  group('WatchlistsState', () {
    final a = Watchlist(id: 'a', name: 'A', symbols: ['TCS']);
    final b = Watchlist(id: 'b', name: 'B');
    final c = Watchlist(id: 'c', name: 'C');

    test('deleting the selected list selects its neighbour', () {
      final s = WatchlistsState(lists: [a, b, c], selectedId: 'b');
      expect(s.removed('b').selectedId, 'c');
      expect(s.select('c').removed('c').selectedId, 'b');
      expect(s.removed('a').selectedId, 'b'); // unaffected
      expect(
        WatchlistsState(lists: [a], selectedId: 'a').removed('a').selectedId,
        isNull,
      );
    });

    test('updating one list keeps the others identical', () {
      final s = WatchlistsState(lists: [a, b], selectedId: 'a');
      final next = s.updated('a', (w) => w.withSymbol('ITC'));
      expect(next.byId('a')!.symbols, ['TCS', 'ITC']);
      expect(identical(next.byId('b'), b), isTrue);
    });

    test('unknown selected id falls back to the first list', () {
      expect(WatchlistsState(lists: [a, b], selectedId: 'zzz').selectedId, 'a');
    });
  });

  test('validateWatchlistName', () {
    final lists = [Watchlist(id: 'a', name: 'Banks')];
    expect(validateWatchlistName('  ', lists), 'Enter a name');
    expect(validateWatchlistName('banks', lists), isNotNull);
    expect(validateWatchlistName('Banks', lists, exceptId: 'a'), isNull);
    expect(validateWatchlistName('IT', lists), isNull);
    expect(validateWatchlistName('x' * 25, lists), isNotNull);
  });

  group('WatchlistsNotifier', () {
    late MemoryStore store;
    late ProviderContainer container;

    setUp(() {
      store = MemoryStore();
      container = ProviderContainer(
        overrides: [keyValueStoreProvider.overrideWithValue(store)],
      );
    });
    tearDown(() => container.dispose());

    Future<WatchlistsNotifier> load() async {
      await container.read(watchlistsProvider.future);
      return container.read(watchlistsProvider.notifier);
    }

    WatchlistsState state() => container.read(watchlistsProvider).requireValue;

    test('first run seeds a default list', () async {
      await load();
      expect(state().lists.single.symbols, WatchlistRepository.defaultSymbols);
    });

    test('reorder and remove update state and persist', () async {
      final n = await load();
      final id = state().selectedId!;
      n.reorder(id, 0, 3); // RELIANCE below HDFCBANK
      expect(state().selected!.symbols, [
        'TCS',
        'HDFCBANK',
        'RELIANCE',
        'INFY',
        'ITC',
      ]);
      n.removeSymbol(id, 'HDFCBANK');
      n.restoreSymbol(id, 'HDFCBANK', 1); // undo puts it back in place
      n.removeSymbol(id, 'INFY');
      expect(state().selected!.symbols, ['TCS', 'HDFCBANK', 'RELIANCE', 'ITC']);

      await Future<void>.delayed(Duration.zero); // let the save complete
      final reloaded = await WatchlistRepository(store).load();
      expect(reloaded.selected!.symbols, [
        'TCS',
        'HDFCBANK',
        'RELIANCE',
        'ITC',
      ]);
    });

    test('create, rename and delete', () async {
      final n = await load();
      expect(n.create('Banks'), isNull);
      expect(n.create('banks'), isNotNull); // duplicate
      final banks = state().selected!;
      expect(banks.name, 'Banks');
      expect(n.rename(banks.id, 'PSU Banks'), isNull);
      n.addSymbol(banks.id, 'SBIN');
      n.addSymbol(banks.id, 'NOTASTOCK'); // ignored
      expect(state().selected!.symbols, ['SBIN']);
      n.delete(banks.id);
      expect(state().lists, hasLength(1));
      expect(state().selected!.name, 'My watchlist');
    });
  });
}
