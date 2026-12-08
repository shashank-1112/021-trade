import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade021/core/constants.dart';
import 'package:trade021/data/models/account.dart';
import 'package:trade021/data/models/holding.dart';
import 'package:trade021/data/models/order.dart';
import 'package:trade021/features/ticket/domain/order_validation.dart';
import 'package:trade021/features/ticket/domain/trade_execution.dart';

Decimal d(String s) => Decimal.parse(s);

void main() {
  group('parseQuantity', () {
    test('accepts positive whole numbers (trimmed)', () {
      expect(parseQuantity('10').quantity, 10);
      expect(parseQuantity(' 7 ').quantity, 7);
      expect(parseQuantity('$kMaxOrderQuantity').quantity, kMaxOrderQuantity);
    });

    final rejected = {
      '': 'Enter a quantity',
      '   ': 'Enter a quantity',
      '0': 'Quantity must be greater than zero',
      '000': 'Quantity must be greater than zero',
      '-5': 'Quantity must be greater than zero',
      '1.5': 'Quantity must be a whole number',
      '10.0': 'Quantity must be a whole number',
      '1,000': 'Quantity must be a whole number',
      'abc': 'Enter a valid number',
      '1e3': 'Enter a valid number',
      '+5': 'Enter a valid number',
      '${kMaxOrderQuantity + 1}': 'Maximum quantity per order is 1,00,00,000',
      '99999999999999999999999': 'Maximum quantity per order is 1,00,00,000',
    };
    rejected.forEach((input, message) {
      test('rejects "$input"', () {
        final result = parseQuantity(input);
        expect(result.quantity, isNull);
        expect(result.error, message);
      });
    });
  });

  group('validateOrder', () {
    String? check({
      OrderSide side = OrderSide.buy,
      int qty = 1,
      String price = '100',
      String balance = '1000',
      int held = 0,
    }) => validateOrder(
      side: side,
      symbol: 'TCS',
      quantity: qty,
      price: d(price),
      balance: d(balance),
      heldQuantity: held,
    );

    test('buy within funds, including exactly the balance', () {
      expect(check(qty: 5), isNull);
      expect(check(qty: 10), isNull); // 10 × 100 == 1000
    });

    test('buy above funds is rejected with how much is affordable', () {
      expect(
        check(qty: 11),
        'Insufficient funds: you can buy up to 10 at this price '
        '(₹1,000.00 available)',
      );
      expect(
        check(qty: 1, balance: '50'),
        'Insufficient funds: ₹50.00 available is less than one share at '
        '₹100.00',
      );
      // One paisa over.
      expect(check(price: '100.01', qty: 10), startsWith('Insufficient funds'));
    });

    test('sell limited to held quantity', () {
      expect(check(side: OrderSide.sell, qty: 3, held: 3), isNull);
      expect(
        check(side: OrderSide.sell, qty: 4, held: 3),
        'You can sell at most 3 TCS',
      );
      expect(
        check(side: OrderSide.sell, qty: 1, held: 0),
        'You do not hold any TCS',
      );
    });

    test('sell does not depend on balance', () {
      expect(
        check(side: OrderSide.sell, qty: 2, held: 2, balance: '0'),
        isNull,
      );
    });
  });

  group('executeOrder', () {
    final t = DateTime.utc(2026, 1, 1);
    TradeResult run(
      Account account,
      OrderSide side,
      int qty,
      String price, {
      String symbol = 'INFY',
    }) => executeOrder(
      account,
      orderId: 'o${account.orders.length}',
      symbol: symbol,
      side: side,
      quantity: qty,
      price: d(price),
      timestamp: t,
    );

    test('buy deducts balance and creates the holding', () {
      final r = run(Account.initial(), OrderSide.buy, 10, '1561.20');
      expect(r.account.balance, d('984388.00'));
      expect(r.account.holdings['INFY'], isA<Holding>());
      expect(r.account.holdings['INFY']!.quantity, 10);
      expect(r.account.holdings['INFY']!.avgCost, d('1561.20'));
      expect(r.order.value, d('15612.00'));
      expect(r.account.orders.single.id, r.order.id);
    });

    test('second buy re-averages cost', () {
      var a = run(Account.initial(), OrderSide.buy, 10, '100').account;
      a = run(a, OrderSide.buy, 5, '130').account;
      expect(a.holdings['INFY']!.quantity, 15);
      expect(a.holdings['INFY']!.avgCost, d('110'));
      expect(a.balance, d('998350')); // 1,000,000 − 1,000 − 650
    });

    test('partial sell credits balance and keeps the average cost', () {
      var a = run(Account.initial(), OrderSide.buy, 10, '100').account;
      a = run(a, OrderSide.sell, 4, '120.05').account;
      expect(a.holdings['INFY']!.quantity, 6);
      expect(a.holdings['INFY']!.avgCost, d('100'));
      expect(a.balance, d('999480.20')); // −1000 + 480.20
      expect(a.orders.first.side, OrderSide.sell); // newest first
    });

    test('selling everything removes the holding', () {
      var a = run(Account.initial(), OrderSide.buy, 3, '100').account;
      a = run(a, OrderSide.sell, 3, '90').account;
      expect(a.holdings, isEmpty);
      expect(a.balance, d('999970'));
    });

    test('rejected orders throw and leave the account untouched', () {
      final start = Account.initial();
      expect(
        () => run(start, OrderSide.buy, 1000, '1561.20'),
        throwsA(isA<OrderRejected>()),
      );
      expect(
        () => run(start, OrderSide.sell, 1, '1561.20'),
        throwsA(isA<OrderRejected>()),
      );
      expect(start.balance, d(kInitialBalance));
      expect(start.orders, isEmpty);
    });

    test('order history is capped', () {
      var a = Account.initial();
      for (var i = 0; i < kMaxStoredOrders + 5; i++) {
        a = run(a, OrderSide.buy, 1, '1').account;
      }
      expect(a.orders, hasLength(kMaxStoredOrders));
      expect(a.holdings['INFY']!.quantity, kMaxStoredOrders + 5);
    });
  });
}
