import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/detail_row.dart';
import '../../data/models/order.dart';
import '../account/account_providers.dart';
import 'order_history_screen.dart';

/// Shown after an order fills: what happened, at what price, and the new
/// balance.
class ConfirmationScreen extends ConsumerWidget {
  const ConfirmationScreen({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(balanceProvider);
    final verb = order.side == OrderSide.buy ? 'Bought' : 'Sold';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order executed'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: context.tradeColors.goldTint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_rounded,
                size: 36,
                color: context.colors.secondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            '$verb ${Fmt.quantity(order.quantity)} ${order.symbol}',
            textAlign: TextAlign.center,
            style: context.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'at ${Fmt.inr(order.price)} per share',
            textAlign: TextAlign.center,
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.tradeColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Column(
                children: [
                  DetailRow(label: 'Side', value: order.side.label),
                  DetailRow(
                    label: 'Quantity',
                    value: Fmt.quantity(order.quantity),
                  ),
                  DetailRow(
                    label: 'Execution price',
                    value: Fmt.inr(order.price),
                  ),
                  DetailRow(
                    label: order.side == OrderSide.buy
                        ? 'Amount debited'
                        : 'Amount credited',
                    value: Fmt.inr(order.value),
                    emphasize: true,
                  ),
                  const Divider(height: AppSpacing.lg),
                  DetailRow(
                    label: 'Available funds',
                    value: balance == null ? '—' : Fmt.inr(balance),
                  ),
                  DetailRow(
                    label: 'Time',
                    value: Fmt.dateTime(order.timestamp),
                  ),
                  DetailRow(label: 'Order ID', value: order.id),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => const OrderHistoryScreen(),
                    ),
                  ),
                  child: const Text('Order history'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
