import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/detail_row.dart';
import '../../core/widgets/state_views.dart';
import '../../data/market/instruments.dart';
import '../../data/models/order.dart';
import '../account/account_providers.dart';
import '../market/widgets/quote_cells.dart';
import 'confirmation_screen.dart';
import 'ticket_providers.dart';

/// Buy/Sell ticket for one stock. Shows the live price and projected order
/// value; the order fills at the live price at the moment of submission.
class TicketScreen extends ConsumerWidget {
  const TicketScreen({
    super.key,
    required this.symbol,
    this.initialSide = OrderSide.buy,
  });

  final String symbol;
  final OrderSide initialSide;

  static const quantityFieldKey = Key('ticket-quantity');
  static const submitButtonKey = Key('ticket-submit');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = (symbol: symbol, initialSide: initialSide);
    final accountStatus = ref.watch(
      accountProvider.select(
        (a) => a.hasValue
            ? _Status.ready
            : (a.hasError ? _Status.error : _Status.loading),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(symbol)),
      // The submit bar is part of the body (not bottomNavigationBar) so the
      // Buy/Sell button stays visible above the keyboard while typing.
      body: switch (accountStatus) {
        _Status.loading => const LoadingView(),
        _Status.error => ErrorView(
          message: 'Your account could not be loaded.',
          onRetry: () => ref.invalidate(accountProvider),
        ),
        _Status.ready => Column(
          children: [
            Expanded(child: _TicketBody(args: args)),
            _SubmitBar(args: args),
          ],
        ),
      },
    );
  }
}

enum _Status { loading, error, ready }

/// Places the order and, on success, replaces the ticket with the
/// confirmation screen. Invalid input just reveals the inline error.
Future<void> submitTicket(
  BuildContext context,
  WidgetRef ref,
  TicketArgs args,
) async {
  final navigator = Navigator.of(context);
  final order = await ref.read(ticketFormProvider(args).notifier).submit();
  if (order != null) {
    await navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => ConfirmationScreen(order: order)),
    );
  }
}

class _TicketBody extends ConsumerWidget {
  const _TicketBody({required this.args});

  final TicketArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final side = ref.watch(ticketFormProvider(args).select((f) => f.side));
    final submitting = ref.watch(
      ticketFormProvider(args).select((f) => f.submitting),
    );
    final notifier = ref.read(ticketFormProvider(args).notifier);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _QuoteHeader(symbol: args.symbol),
        const SizedBox(height: AppSpacing.xl),
        SegmentedButton<OrderSide>(
          segments: const [
            ButtonSegment(value: OrderSide.buy, label: Text('Buy')),
            ButtonSegment(value: OrderSide.sell, label: Text('Sell')),
          ],
          selected: {side},
          showSelectedIcon: false,
          onSelectionChanged: submitting
              ? null
              : (selection) => notifier.setSide(selection.first),
        ),
        const SizedBox(height: AppSpacing.lg),
        _QuantityField(args: args, enabled: !submitting),
        const SizedBox(height: AppSpacing.lg),
        _OrderSummary(args: args),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Market order. It fills at the live price at the moment you '
          'confirm, which may differ slightly from the price shown.',
          style: context.textTheme.bodySmall?.copyWith(
            color: context.tradeColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _QuoteHeader extends StatelessWidget {
  const _QuoteHeader({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          instrumentFor(symbol)?.name ?? symbol,
          style: context.textTheme.bodyMedium?.copyWith(
            color: context.tradeColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.md,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            LivePrice(
              symbol,
              style: context.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            LiveChange(symbol, style: context.textTheme.bodyMedium),
          ],
        ),
      ],
    );
  }
}

class _QuantityField extends ConsumerStatefulWidget {
  const _QuantityField({required this.args, required this.enabled});

  final TicketArgs args;
  final bool enabled;

  @override
  ConsumerState<_QuantityField> createState() => _QuantityFieldState();
}

class _QuantityFieldState extends ConsumerState<_QuantityField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = ref.watch(
      ticketSummaryProvider(widget.args).select((s) => s.error),
    );
    return TextField(
      key: TicketScreen.quantityFieldKey,
      controller: _controller,
      enabled: widget.enabled,
      autofocus: true,
      keyboardType: const TextInputType.numberWithOptions(),
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => submitTicket(context, ref, widget.args),
      // Length cap only; everything else is validated with an inline error
      // rather than silently swallowed.
      inputFormatters: [LengthLimitingTextInputFormatter(12)],
      style: context.textTheme.titleMedium,
      decoration: InputDecoration(
        labelText: 'Quantity',
        hintText: '0',
        suffixText: 'shares',
        errorText: error,
        errorMaxLines: 3,
      ),
      onChanged: ref.read(ticketFormProvider(widget.args).notifier).setQuantity,
    );
  }
}

class _OrderSummary extends ConsumerWidget {
  const _OrderSummary({required this.args});

  final TicketArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(ticketSummaryProvider(args));
    final side = ref.watch(ticketFormProvider(args).select((f) => f.side));
    final value = summary.orderValue;
    final balance = summary.balance;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Column(
          children: [
            DetailRow(label: 'Live price', value: Fmt.inr(summary.ltp)),
            DetailRow(
              label: side == OrderSide.buy
                  ? 'Order value (approx.)'
                  : 'Sale value (approx.)',
              value: value == null ? '—' : Fmt.inr(value),
              emphasize: true,
            ),
            const Divider(height: AppSpacing.lg),
            DetailRow(
              label: 'Available funds',
              value: balance == null ? '—' : Fmt.inr(balance),
            ),
            DetailRow(
              label: 'You hold',
              value: '${Fmt.quantity(summary.heldQuantity)} shares',
            ),
          ],
        ),
      ),
    );
  }
}

class _SubmitBar extends ConsumerWidget {
  const _SubmitBar({required this.args});

  final TicketArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final form = ref.watch(ticketFormProvider(args));
    final quantity = ref.watch(
      ticketSummaryProvider(args).select((s) => s.quantity),
    );
    final label = quantity == null
        ? '${form.side.label} ${args.symbol}'
        : '${form.side.label} ${Fmt.quantity(quantity)} ${args.symbol}';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: FilledButton(
          key: TicketScreen.submitButtonKey,
          onPressed: form.submitting
              ? null
              : () => submitTicket(context, ref, args),
          child: form.submitting
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(label),
        ),
      ),
    );
  }
}
