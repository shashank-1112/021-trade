import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/state_views.dart';
import '../../data/market/instruments.dart';
import 'market_providers.dart';
import 'widgets/quote_cells.dart';

/// Callback used by rows to open the order ticket for a symbol.
typedef OpenTicket = void Function(BuildContext context, String symbol);

/// All 10 stocks with live prices. Prices come from the app-wide feed, which
/// is local and synchronous, so there is no loading phase here.
class MarketScreen extends ConsumerWidget {
  const MarketScreen({super.key, required this.onOpenTicket});

  final OpenTicket onOpenTicket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final symbols = ref.watch(marketFeedProvider).symbols;
    if (symbols.isEmpty) {
      return const EmptyView(
        icon: Icons.show_chart,
        title: 'No instruments',
        message: 'The market feed has no stocks to show.',
      );
    }
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(
          child: SectionHeader('All stocks', trailing: _FeedStatus()),
        ),
        SliverList.separated(
          itemCount: symbols.length,
          separatorBuilder: (_, _) => const Divider(indent: AppSpacing.lg),
          itemBuilder: (context, i) {
            final symbol = symbols[i];
            return RepaintBoundary(
              key: ValueKey(symbol),
              child: _MarketRow(
                symbol: symbol,
                onTap: () => onOpenTicket(context, symbol),
              ),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
      ],
    );
  }
}

class _MarketRow extends StatelessWidget {
  const _MarketRow({required this.symbol, required this.onTap});

  final String symbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = instrumentFor(symbol)?.name ?? '';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    symbol,
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: context.tradeColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                LivePrice(symbol),
                const SizedBox(height: 2),
                LiveChange(symbol),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Quiet indicator of the feed's mode and rate.
class _FeedStatus extends ConsumerWidget {
  const _FeedStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(feedModeProvider);
    final perSecond = (mode.ticksPerSecondPerStock * kInstruments.length)
        .round();
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: context.colors.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Flexible(
            child: Text(
              // Plain "Live" normally; the rate only matters in the debug mode.
              mode == FeedMode.normal
                  ? 'Live'
                  : 'Stress test · $perSecond updates/s',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.labelSmall?.copyWith(
                color: context.tradeColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
