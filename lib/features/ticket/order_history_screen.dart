import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/order.dart';
import '../account/account_providers.dart';

/// All executed orders, newest first.
class OrderHistoryScreen extends ConsumerWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(
      accountProvider.select((a) => a.whenData((acc) => acc.orders)),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Order history')),
      body: switch (orders) {
        AsyncData(:final value) when value.isEmpty => const EmptyView(
          icon: Icons.receipt_long_outlined,
          title: 'No orders yet',
          message: 'Orders you place will appear here.',
        ),
        AsyncData(:final value) => ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          itemCount: value.length,
          separatorBuilder: (_, _) => const Divider(indent: AppSpacing.lg),
          itemBuilder: (context, i) =>
              _OrderRow(key: ValueKey(value[i].id), order: value[i]),
        ),
        AsyncError() => ErrorView(
          message: 'Your orders could not be loaded.',
          onRetry: () => ref.invalidate(accountProvider),
        ),
        _ => const LoadingView(),
      },
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final secondary = context.textTheme.bodySmall?.copyWith(
      color: context.tradeColors.textSecondary,
    );
    final strong = context.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: isBuy ? context.tradeColors.goldTint : null,
              border: Border.all(color: context.tradeColors.hairline),
              borderRadius: BorderRadius.circular(AppRadii.sm / 2),
            ),
            child: Text(
              order.side.label.toUpperCase(),
              textAlign: TextAlign.center,
              style: context.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: isBuy ? context.colors.secondary : null,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              children: [
                _Line(
                  leading: Text(order.symbol, style: strong),
                  trailing: Text(Fmt.inr(order.value), style: strong),
                ),
                const SizedBox(height: 2),
                _Line(
                  leading: Text(
                    '${Fmt.quantity(order.quantity)} × ${Fmt.price(order.price)}',
                    style: secondary,
                  ),
                  trailing: Text(
                    Fmt.dateTime(order.timestamp),
                    style: secondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Leading and trailing text on one line. When they don't fit side by side
/// (very large text), the trailing part drops below and keeps its alignment.
class _Line extends StatelessWidget {
  const _Line({required this.leading, required this.trailing});

  final Widget leading;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: AppSpacing.sm,
        children: [leading, trailing],
      ),
    );
  }
}
