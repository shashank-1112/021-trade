import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade021/app.dart';
import 'package:trade021/core/widgets/brand_logo.dart';
import 'package:trade021/data/market/market_feed.dart';
import 'package:trade021/data/repositories/providers.dart';
import 'package:trade021/data/storage/key_value_store.dart';
import 'package:trade021/features/market/market_providers.dart';
import 'package:trade021/features/splash/splash_screen.dart';

void main() {
  Widget app({bool reduceMotion = false}) => ProviderScope(
    overrides: [
      keyValueStoreProvider.overrideWithValue(MemoryStore()),
      // Idle feed: no ticks, so frames settle.
      marketFeedProvider.overrideWith((ref) {
        final feed = MarketFeed();
        ref.onDispose(feed.dispose);
        return feed;
      }),
    ],
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: const TradeApp(),
    ),
  );

  testWidgets('logo draws in, then the app appears', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump();
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(BrandLogo), findsOneWidget);
    expect(find.text('My watchlist'), findsNothing);

    // Data is loaded, but the animation still plays to the end.
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('My watchlist'), findsOneWidget);
  });

  testWidgets('with reduced motion the app appears without the animation', (
    tester,
  ) async {
    await tester.pumpWidget(app(reduceMotion: true));
    await tester.pump(); // data loads
    await tester.pump(const Duration(milliseconds: 450)); // switcher fade
    expect(find.text('My watchlist'), findsOneWidget);
  });

  test('timeline draws every part and ends complete', () {
    final start = SplashTimeline.logoAt(0);
    expect([start.zero, start.two, start.bar, start.arrow], [0, 0, 0, 0]);
    final end = SplashTimeline.logoAt(1);
    expect([end.zero, end.two, end.bar, end.arrow], [1, 1, 1, 1]);
  });
}
