import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade021/app.dart';
import 'package:trade021/core/theme/app_theme.dart';
import 'package:trade021/data/market/market_feed.dart';
import 'package:trade021/data/models/order.dart';
import 'package:trade021/data/repositories/providers.dart';
import 'package:trade021/data/storage/key_value_store.dart';
import 'package:trade021/features/account/account_providers.dart';
import 'package:trade021/features/market/market_providers.dart';
import 'package:trade021/features/ticket/confirmation_screen.dart';
import 'package:trade021/features/ticket/order_history_screen.dart';
import 'package:trade021/features/ticket/ticket_screen.dart';

/// Every screen must lay out without overflow on a small phone at 200%
/// text (accessibility.md › Vision: "enlarge text by at least 200 percent").
void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('all screens lay out at ${scale}x text on a 360dp phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360 * 3, 780 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [
          keyValueStoreProvider.overrideWithValue(MemoryStore()),
          marketFeedProvider.overrideWith((ref) {
            final feed = MarketFeed();
            ref.onDispose(feed.dispose);
            return feed;
          }),
        ],
      );
      await container.read(accountProvider.future);
      final order = await container
          .read(accountProvider.notifier)
          .placeOrder(symbol: 'BHARTIARTL', side: OrderSide.buy, quantity: 400);
      await container
          .read(accountProvider.notifier)
          .placeOrder(symbol: 'LT', side: OrderSide.buy, quantity: 12);
      expect(order.value > Decimal.zero, isTrue);

      Future<void> show(Widget screen) async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MediaQuery(
              data: MediaQueryData(
                size: const Size(360, 780),
                textScaler: TextScaler.linear(scale),
              ),
              child: screen,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(const TradeApp());
      await tester.pump(const Duration(seconds: 3)); // past the splash
      await tester.pumpAndSettle();
      for (final tab in ['Market', 'Holdings', 'Watchlist']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
      }
      final app = MaterialApp(
        theme: AppTheme.light(),
        home: const TicketScreen(symbol: 'BHARTIARTL'),
      );
      await show(app);
      await tester.enterText(find.byKey(TicketScreen.quantityFieldKey), '9999');
      await tester.pumpAndSettle();
      await show(
        MaterialApp(
          theme: AppTheme.light(),
          home: ConfirmationScreen(order: order),
        ),
      );
      await show(
        MaterialApp(theme: AppTheme.light(), home: const OrderHistoryScreen()),
      );

      await tester.pumpWidget(const SizedBox());
      container.dispose();
    });
  }
}
