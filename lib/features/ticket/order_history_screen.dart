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
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(vertical: 2),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.symbol,
                  style: context.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${Fmt.quantity(order.quantity)} × ${Fmt.price(order.price)}',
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
              Text(
                Fmt.inr(order.value),
                style: context.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                Fmt.dateTime(order.timestamp),
                style: context.textTheme.bodySmall?.copyWith(
                  color: context.tradeColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
