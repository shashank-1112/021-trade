import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade021/core/theme/app_theme.dart';
import 'package:trade021/data/market/market_feed.dart';
import 'package:trade021/data/repositories/providers.dart';
import 'package:trade021/data/storage/key_value_store.dart';
import 'package:trade021/features/account/account_providers.dart';
import 'package:trade021/features/market/market_providers.dart';
import 'package:trade021/features/ticket/ticket_screen.dart';

void main() {
  late ProviderContainer container;

  Future<void> pumpTicket(WidgetTester tester, {String symbol = 'ITC'}) async {
    container = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryStore()),
        // A feed that is never started: prices stay at the base price
        // (ITC = 406.80), so expectations are exact and no timers run.
        marketFeedProvider.overrideWith((ref) {
          final feed = MarketFeed();
          ref.onDispose(feed.dispose);
          return feed;
        }),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => TicketScreen(symbol: symbol),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> tearDownTicket(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
  }

  Finder qtyField() => find.byKey(TicketScreen.quantityFieldKey);
  Finder submit() => find.byKey(TicketScreen.submitButtonKey);

  Future<void> enterQty(WidgetTester tester, String text) async {
    await tester.enterText(qtyField(), text);
    await tester.pump();
  }

  testWidgets('shows inline errors for invalid quantities', (tester) async {
    await pumpTicket(tester);

    // Submitting an empty form reveals the error instead of placing an order.
    await tester.tap(submit());
    await tester.pump();
    expect(find.text('Enter a quantity'), findsOneWidget);

    await enterQty(tester, '1.5');
    expect(find.text('Quantity must be a whole number'), findsOneWidget);

    await enterQty(tester, '-3');
    expect(find.text('Quantity must be greater than zero'), findsOneWidget);

    await enterQty(tester, '0');
    expect(find.text('Quantity must be greater than zero'), findsOneWidget);

    await enterQty(tester, 'abc');
    expect(find.text('Enter a valid number'), findsOneWidget);

    await enterQty(tester, '99999999999');
    expect(
      find.text('Maximum quantity per order is 1,00,00,000'),
      findsOneWidget,
    );

    // 9,999,999 × 406.80 is far above the ₹10,00,000 balance.
    await enterQty(tester, '9999999');
    expect(find.textContaining('Insufficient funds'), findsOneWidget);

    // Selling a stock that is not held.
    await enterQty(tester, '5');
    await tester.tap(find.text('Sell'));
    await tester.pump();
    expect(find.text('You do not hold any ITC'), findsOneWidget);

    // Invalid submissions never touched the account.
    await tester.tap(submit());
    await tester.pump();
    expect(container.read(accountProvider).requireValue.orders, isEmpty);

    await tearDownTicket(tester);
  });

  testWidgets('valid buy executes once, even with rapid taps', (tester) async {
    await pumpTicket(tester);

    await enterQty(tester, '10');
    expect(find.text('₹4,068.00'), findsOneWidget); // projected 10 × 406.80
    expect(find.text('Buy 10 ITC'), findsOneWidget);

    // Two taps before any rebuild: the second must be ignored.
    await tester.tap(submit());
    await tester.tap(submit(), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Bought 10 ITC'), findsOneWidget);
    final account = container.read(accountProvider).requireValue;
    expect(account.orders, hasLength(1));
    expect(account.balance, Decimal.parse('995932.00'));
    expect(account.holdings['ITC']!.quantity, 10);
    expect(account.holdings['ITC']!.avgCost, Decimal.parse('406.80'));

    await tearDownTicket(tester);
  });
}
