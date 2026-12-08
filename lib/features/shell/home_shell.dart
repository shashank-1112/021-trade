import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';

import '../holdings/holdings_screen.dart';
import '../market/market_providers.dart';
import '../market/market_screen.dart';
import '../ticket/ticket_navigation.dart';
import '../watchlist/watchlist_screen.dart';

/// Root scaffold: app bar and bottom navigation between the three tabs.
///
/// Tabs live in an [IndexedStack] so each keeps its scroll position. Hidden
/// tabs are muted via TickerMode, which also pauses their provider
/// subscriptions, so off-screen rows do not rebuild on ticks; they pick up
/// the latest prices the moment they are shown again.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    const tabs = <Widget>[
      WatchlistScreen(onOpenTicket: openTicket),
      MarketScreen(onOpenTicket: openTicket),
      HoldingsScreen(onOpenTicket: openTicket),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const _Wordmark(),
        actions: [
          IconButton(
            tooltip: 'Order history',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => openOrderHistory(context),
          ),
          const _DebugMenu(),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < tabs.length; i++)
            TickerMode(enabled: i == _index, child: tabs[i]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Watchlist',
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart_outlined),
            selectedIcon: Icon(Icons.show_chart),
            label: 'Market',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Holdings',
          ),
        ],
      ),
    );
  }
}

/// "021 Trade" with the numerals as the app's single brand mark: deep gold,
/// heavy weight. This is the only place the brand colour is used as type.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '021',
            style: TextStyle(
              color: context.colors.secondary,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const TextSpan(
            text: ' Trade',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
      semanticsLabel: '021 Trade',
    );
  }
}

/// Overflow menu holding the developer-only stress-test switch.
class _DebugMenu extends ConsumerWidget {
  const _DebugMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(feedModeProvider);
    return PopupMenuButton<void>(
      tooltip: 'More',
      icon: const Icon(Icons.more_vert),
      itemBuilder: (context) => [
        CheckedPopupMenuItem<void>(
          checked: mode == FeedMode.stress,
          onTap: () => ref.read(feedModeProvider.notifier).toggle(),
          child: const Text('Stress-test feed (debug)'),
        ),
      ],
    );
  }
}
