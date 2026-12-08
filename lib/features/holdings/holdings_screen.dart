import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/state_views.dart';
import '../account/account_providers.dart';
import '../market/market_screen.dart' show OpenTicket;
import 'domain/holdings_aggregation.dart';
import 'holdings_providers.dart';

class HoldingsScreen extends ConsumerWidget {
  const HoldingsScreen({super.key, required this.onOpenTicket});

  final OpenTicket onOpenTicket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(
      accountProvider.select(
        (a) => a.hasValue
            ? _Status.ready
            : (a.hasError ? _Status.error : _Status.loading),
      ),
    );
    switch (status) {
      case _Status.loading:
        return const LoadingView();
      case _Status.error:
        return ErrorView(
          message: 'Your holdings could not be loaded.',
          onRetry: () => ref.invalidate(accountProvider),
        );
      case _Status.ready:
        break;
    }

    final order = ref.watch(holdingsOrderProvider);
    final symbols = order?.symbols ?? const <String>[];
    if (symbols.isEmpty) {
      return const Column(
        children: [
          _FundsBar(),
          Expanded(
            child: EmptyView(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No holdings yet',
              message: 'Stocks you buy will appear here with live P&L.',
            ),
          ),
        ],
      );
    }

    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: _SummaryCard()),
        const SliverToBoxAdapter(child: _FundsBar()),
        SliverToBoxAdapter(
          child: SectionHeader(
            'Holdings (${symbols.length})',
            trailing: const _SortMenu(),
          ),
        ),
        SliverList.separated(
          itemCount: symbols.length,
          separatorBuilder: (_, _) => const Divider(indent: AppSpacing.lg),
          itemBuilder: (context, i) {
            final symbol = symbols[i];
            // Keyed by symbol: when prices re-sort rows, each row's element
            // moves with its stock instead of being rebuilt in place.
            return RepaintBoundary(
              key: ValueKey(symbol),
              child: _HoldingTile(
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

enum _Status { loading, error, ready }

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(holdingsSummaryProvider);
    if (summary == null) return const SizedBox.shrink();
    final pnlColor = context.tradeColors.forSign(summary.pnl.sign);
    final labelStyle = context.textTheme.labelMedium?.copyWith(
      color: context.tradeColors.textSecondary,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        0,
      ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total P&L', style: labelStyle),
              const SizedBox(height: AppSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      Fmt.signedInr(summary.pnl),
                      style: context.textTheme.headlineSmall?.copyWith(
                        color: pnlColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    Fmt.percent(summary.pnlPct),
                    style: context.textTheme.titleSmall?.copyWith(
                      color: pnlColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: _Figure(
                      label: 'Invested',
                      value: Fmt.inr(summary.invested),
                    ),
                  ),
                  Expanded(
                    child: _Figure(
                      label: 'Current value',
                      value: Fmt.inr(summary.currentValue),
                      alignEnd: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.textTheme.labelMedium?.copyWith(
            color: context.tradeColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: context.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Available cash, shown on the Holdings tab.
class _FundsBar extends ConsumerWidget {
  const _FundsBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(balanceProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      // Wrap: label and amount share a line when they fit, and the amount
      // drops below the label at very large text sizes.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        children: [
          Text(
            'Available funds',
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.tradeColors.textSecondary,
            ),
          ),
          Text(
            balance == null ? '—' : Fmt.inr(balance),
            style: context.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SortMenu extends ConsumerWidget {
  const _SortMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(holdingsSortProvider);
    return PopupMenuButton<HoldingsSort>(
      tooltip: 'Sort holdings',
      initialValue: sort,
      onSelected: ref.read(holdingsSortProvider.notifier).set,
      itemBuilder: (_) => [
        for (final s in HoldingsSort.values)
          CheckedPopupMenuItem(
            value: s,
            checked: s == sort,
            child: Text(s.label),
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sort, size: 18, color: context.colors.secondary),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  'Sort: ${sort.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelMedium?.copyWith(
                    color: context.colors.secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HoldingTile extends ConsumerWidget {
  const _HoldingTile({required this.symbol, required this.onTap});

  final String symbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final row = ref.watch(holdingRowProvider(symbol));
    if (row == null) return const SizedBox.shrink();
    final pnlColor = context.tradeColors.forSign(row.pnl.sign);
    final secondary = context.textTheme.bodySmall?.copyWith(
      color: context.tradeColors.textSecondary,
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.symbol,
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Qty ${Fmt.quantity(row.quantity)} · '
                    'Avg ${Fmt.price(row.avgCost)}',
                    style: secondary,
                  ),
                  const SizedBox(height: 2),
                  Text('LTP ${Fmt.price(row.ltp)}', style: secondary),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Fmt.signed(row.pnl),
                  style: context.textTheme.titleSmall?.copyWith(
                    color: pnlColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  Fmt.percent(row.pnlPct),
                  style: context.textTheme.bodySmall?.copyWith(
                    color: pnlColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text('Value ${Fmt.price(row.currentValue)}', style: secondary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
