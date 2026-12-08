import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade021/core/constants.dart';
import 'package:trade021/data/models/account.dart';
import 'package:trade021/data/models/holding.dart';
import 'package:trade021/data/models/order.dart';
import 'package:trade021/data/repositories/account_repository.dart';
import 'package:trade021/data/repositories/watchlist_repository.dart';
import 'package:trade021/data/storage/key_value_store.dart';

void main() {
  group('AccountRepository', () {
    test('round-trips balance, holdings and orders exactly', () async {
      final store = MemoryStore();
      final repo = AccountRepository(store);
      final account = Account(
        balance: Decimal.parse('984387.95'),
        holdings: {
          'INFY': Holding(
            symbol: 'INFY',
            quantity: 10,
            avgCost: Decimal.parse('1561.2005'),
          ),
        },
        orders: [
          Order(
            id: 'o1',
            symbol: 'INFY',
            side: OrderSide.buy,
            quantity: 10,
            price: Decimal.parse('1561.20'),
            value: Decimal.parse('15612.00'),
            timestamp: DateTime.utc(2026, 12, 8, 10),
          ),
        ],
      );
      await repo.save(account);
      expect(store.data[AccountRepository.storageKey], contains('"984387.95"'));

      final loaded = await repo.load();
      expect(loaded.balance, account.balance);
      expect(loaded.holdings['INFY'], account.holdings['INFY']);
      expect(loaded.orders.single.price, Decimal.parse('1561.20'));
      expect(loaded.orders.single.timestamp, DateTime.utc(2026, 12, 8, 10));
    });

    test('missing data gives the initial ₹10,00,000 account', () async {
      final a = await AccountRepository(MemoryStore()).load();
      expect(a.balance, Decimal.parse(kInitialBalance));
      expect(a.holdings, isEmpty);
    });

    for (final raw in [
      'not json',
      '[]',
      '{"balance": 5}',
      '{"balance":"abc","holdings":[],"orders":[]}',
      '{"balance":"-1","holdings":[],"orders":[]}',
    ]) {
      test('corrupt document "$raw" falls back to defaults', () async {
        final store = MemoryStore({AccountRepository.storageKey: raw});
        final a = await AccountRepository(store).load();
        expect(a.balance, Decimal.parse(kInitialBalance));
        expect(a.orders, isEmpty);
      });
    }

    test('bad entries are dropped, good ones kept', () {
      final a = AccountRepository.parse('''
        {"balance":"5000.50",
         "holdings":[
           {"symbol":"TCS","qty":2,"avgCost":"3000"},
           {"symbol":"TCS","qty":9,"avgCost":"1"},
           {"symbol":"FAKE","qty":1,"avgCost":"10"},
           {"symbol":"ITC","qty":-1,"avgCost":"10"},
           {"symbol":"SBIN","qty":1.5,"avgCost":"10"},
           {"symbol":"LT","qty":1,"avgCost":"NaN"},
           "garbage"
         ],
         "orders":[
           {"id":"x","symbol":"TCS","side":"buy","qty":2,"price":"3000",
            "value":"6000","ts":"2026-12-08T10:00:00.000Z"},
           {"id":"y","symbol":"TCS","side":"hold","qty":2,"price":"3000",
            "value":"6000","ts":"2026-12-08T10:00:00.000Z"},
           null
         ]}''')!;
      expect(a.balance, Decimal.parse('5000.50'));
      expect(a.holdings.keys, ['TCS']);
      expect(a.holdings['TCS']!.quantity, 2);
      expect(a.orders.single.id, 'x');
    });
  });

  group('WatchlistRepository', () {
    test('corrupt JSON falls back to the default list', () async {
      final store = MemoryStore({WatchlistRepository.storageKey: '{oops'});
      final s = await WatchlistRepository(store).load();
      expect(s.lists.single.symbols, WatchlistRepository.defaultSymbols);
    });

    test('unknown symbols, duplicates and bad lists are dropped', () {
      final s = WatchlistRepository.parse('''
        {"selectedId":"b","lists":[
          {"id":"a","name":"One","symbols":["TCS","FAKE","TCS",7,"ITC"]},
          {"id":"a","name":"Dup id","symbols":[]},
          {"id":"b","name":"  Two  ","symbols":[]},
          {"name":"No id","symbols":[]}
        ]}''')!;
      expect(s.lists.map((w) => w.id), ['a', 'b']);
      expect(s.byId('a')!.symbols, ['TCS', 'ITC']);
      expect(s.byId('b')!.name, 'Two');
      expect(s.selectedId, 'b');
    });

    test('an intentionally empty set of lists is kept', () {
      final s = WatchlistRepository.parse('{"selectedId":null,"lists":[]}')!;
      expect(s.lists, isEmpty);
    });
  });
}
