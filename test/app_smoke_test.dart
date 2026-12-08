import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade021/app.dart';
import 'package:trade021/data/repositories/providers.dart';
import 'package:trade021/data/storage/key_value_store.dart';

void main() {
  testWidgets('app boots, shows default watchlist and live market', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [keyValueStoreProvider.overrideWithValue(MemoryStore())],
        child: const TradeApp(),
      ),
    );
    await tester.pump(); // let the async load complete
    // Play through the launch animation and the fade to the app.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('021 Trade'), findsOneWidget);
    expect(find.text('My watchlist'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);

    await tester.tap(find.text('Market'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('ICICIBANK'), findsOneWidget);

    // Let a few batches of ticks flow through, then tear down cleanly.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
  });
}
