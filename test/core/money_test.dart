import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade021/core/format/formatters.dart';
import 'package:trade021/core/money/money.dart';

Decimal d(String s) => Decimal.parse(s);

void main() {
  group('Money', () {
    test('orderValue is exact (no floating-point drift)', () {
      // 0.1 + 0.2 style traps: 3 × 0.10 must be exactly 0.30.
      expect(Money.orderValue(3, d('0.10')), d('0.30'));
      expect(Money.orderValue(7, d('1452.35')), d('10166.45'));
    });

    test('orderValue handles very large quantities exactly', () {
      expect(Money.orderValue(10000000, d('4012.75')), d('40127500000.00'));
    });

    test('divide rounds half-up at the given scale', () {
      expect(Money.divide(d('10'), d('3'), scale: 2), d('3.33'));
      expect(Money.divide(d('20'), d('3'), scale: 2), d('6.67'));
      expect(Money.divide(d('1'), d('8'), scale: 2), d('0.13')); // 0.125
      expect(Money.divide(d('-1'), d('8'), scale: 2), d('-0.13'));
    });

    test('divide by zero throws', () {
      expect(
        () => Money.divide(d('1'), Decimal.zero, scale: 2),
        throwsArgumentError,
      );
    });

    test('roundToTick snaps to the nearest 0.05', () {
      expect(Money.roundToTick(d('100.02')), d('100.00'));
      expect(Money.roundToTick(d('100.03')), d('100.05'));
      expect(Money.roundToTick(d('100.075')), d('100.10'));
    });

    test('percentOf is 2 dp and zero-safe', () {
      expect(Money.percentOf(d('12.35'), d('1452.30')), d('0.85'));
      expect(Money.percentOf(d('-50'), d('200')), d('-25'));
      expect(Money.percentOf(d('5'), Decimal.zero), Decimal.zero);
    });

    group('weightedAverage', () {
      test('simple average of two lots', () {
        // 10 @ 100 + 5 @ 130 = 1650 / 15 = 110
        expect(
          Money.weightedAverage(
            heldQty: 10,
            heldAvg: d('100'),
            addQty: 5,
            price: d('130'),
          ),
          d('110'),
        );
      });

      test('non-terminating result is rounded half-up to 4 dp', () {
        // 1 @ 100 + 2 @ 100.05 = 300.10 / 3 = 100.0333…
        expect(
          Money.weightedAverage(
            heldQty: 1,
            heldAvg: d('100'),
            addQty: 2,
            price: d('100.05'),
          ),
          d('100.0333'),
        );
        // 2 @ 100 + 1 @ 100.05 = 300.05 / 3 = 100.01666… → 100.0167
        expect(
          Money.weightedAverage(
            heldQty: 2,
            heldAvg: d('100'),
            addQty: 1,
            price: d('100.05'),
          ),
          d('100.0167'),
        );
      });

      test('from zero holding equals the price', () {
        expect(
          Money.weightedAverage(
            heldQty: 0,
            heldAvg: Decimal.zero,
            addQty: 4,
            price: d('406.80'),
          ),
          d('406.80'),
        );
      });

      test('rejects non-positive additions', () {
        expect(
          () => Money.weightedAverage(
            heldQty: 1,
            heldAvg: d('1'),
            addQty: 0,
            price: d('1'),
          ),
          throwsArgumentError,
        );
      });
    });
  });

  group('Fmt', () {
    test('INR uses Indian grouping and 2 decimals', () {
      expect(Fmt.inr(d('1000000')), '₹10,00,000.00');
      expect(Fmt.inr(d('1234567.891')), '₹12,34,567.89');
      expect(Fmt.inr(d('999')), '₹999.00');
      expect(Fmt.inr(d('0.005')), '₹0.01');
      expect(Fmt.inr(d('-1234.5')), '-₹1,234.50');
    });

    test('signed and percent formats', () {
      expect(Fmt.signed(d('12.345')), '+12.35');
      expect(Fmt.signed(d('-0.5')), '-0.50');
      expect(Fmt.signed(Decimal.zero), '0.00');
      expect(Fmt.percent(d('0.85')), '+0.85%');
      expect(Fmt.signedInr(d('-1500')), '-₹1,500.00');
    });

    test('amounts beyond the int range are grouped exactly', () {
      expect(
        Fmt.inr(d('123456789012345678.25')),
        '₹1,23,45,67,89,01,23,45,678.25',
      );
    });

    test('quantity grouping', () {
      expect(Fmt.quantity(10000000), '1,00,00,000');
      expect(Fmt.quantity(5), '5');
    });
  });
}
