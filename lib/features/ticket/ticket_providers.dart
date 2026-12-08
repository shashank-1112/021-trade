import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money/money.dart';
import '../../data/models/order.dart';
import '../account/account_providers.dart';
import '../market/market_providers.dart';
import 'domain/order_validation.dart';
import 'domain/trade_execution.dart';

/// Identifies one open ticket: the stock and the side it opened with.
typedef TicketArgs = ({String symbol, OrderSide initialSide});

/// Raw form input for a ticket.
@immutable
class TicketForm {
  const TicketForm({
    required this.side,
    this.quantityText = '',
    this.touched = false,
    this.submitting = false,
    this.submitError,
  });

  final OrderSide side;
  final String quantityText;

  /// Errors are shown once the user has typed or tried to submit.
  final bool touched;

  /// True from the moment Submit is accepted; blocks a second submit.
  final bool submitting;

  /// Error from the last submission attempt (e.g. price moved past funds).
  final String? submitError;

  TicketForm copyWith({
    OrderSide? side,
    String? quantityText,
    bool? touched,
    bool? submitting,
    String? submitError,
    bool clearSubmitError = false,
  }) => TicketForm(
    side: side ?? this.side,
    quantityText: quantityText ?? this.quantityText,
    touched: touched ?? this.touched,
    submitting: submitting ?? this.submitting,
    submitError: clearSubmitError ? null : (submitError ?? this.submitError),
  );

  @override
  bool operator ==(Object other) =>
      other is TicketForm &&
      other.side == side &&
      other.quantityText == quantityText &&
      other.touched == touched &&
      other.submitting == submitting &&
      other.submitError == submitError;

  @override
  int get hashCode =>
      Object.hash(side, quantityText, touched, submitting, submitError);
}

final ticketFormProvider = NotifierProvider.autoDispose
    .family<TicketFormNotifier, TicketForm, TicketArgs>(TicketFormNotifier.new);

class TicketFormNotifier extends Notifier<TicketForm> {
  TicketFormNotifier(this.args);

  final TicketArgs args;

  @override
  TicketForm build() => TicketForm(side: args.initialSide);

  void setSide(OrderSide side) {
    if (state.submitting) return;
    state = state.copyWith(side: side, clearSubmitError: true);
  }

  void setQuantity(String text) {
    if (state.submitting) return;
    state = state.copyWith(
      quantityText: text,
      touched: true,
      clearSubmitError: true,
    );
  }

  /// Validates and places the order. Returns the executed order, or null if
  /// blocked (invalid input, already submitting, or rejected).
  Future<Order?> submit() async {
    // Checked and set synchronously, so rapid taps cannot submit twice.
    if (state.submitting) return null;
    final parsed = parseQuantity(state.quantityText);
    final quantity = parsed.quantity;
    if (quantity == null) {
      state = state.copyWith(touched: true);
      return null;
    }
    state = state.copyWith(
      touched: true,
      submitting: true,
      clearSubmitError: true,
    );
    try {
      final order = await ref
          .read(accountProvider.notifier)
          .placeOrder(
            symbol: args.symbol,
            side: state.side,
            quantity: quantity,
          );
      // Stay in "submitting" so the button remains disabled until the
      // screen navigates away.
      return order;
    } on OrderRejected catch (e) {
      if (ref.mounted) {
        state = state.copyWith(submitting: false, submitError: e.message);
      }
      return null;
    }
  }
}

/// Everything the ticket displays, derived from the form, the live quote and
/// the account. Recomputed on each price batch while the ticket is open.
@immutable
class TicketSummary {
  const TicketSummary({
    required this.ltp,
    required this.quantity,
    required this.orderValue,
    required this.balance,
    required this.heldQuantity,
    required this.error,
  });

  final Decimal ltp;
  final int? quantity;

  /// Projected `quantity × live LTP`; null without a valid quantity.
  final Decimal? orderValue;
  final Decimal? balance;
  final int heldQuantity;

  /// Inline error to show under the quantity field, if any.
  final String? error;

  @override
  bool operator ==(Object other) =>
      other is TicketSummary &&
      other.ltp == ltp &&
      other.quantity == quantity &&
      other.orderValue == orderValue &&
      other.balance == balance &&
      other.heldQuantity == heldQuantity &&
      other.error == error;

  @override
  int get hashCode =>
      Object.hash(ltp, quantity, orderValue, balance, heldQuantity, error);
}

final ticketSummaryProvider = Provider.autoDispose
    .family<TicketSummary, TicketArgs>((ref, args) {
      final form = ref.watch(ticketFormProvider(args));
      final ltp = ref.watch(quoteProvider(args.symbol).select((q) => q.ltp));
      final balance = ref.watch(balanceProvider);
      final held = ref.watch(heldQuantityProvider(args.symbol));

      final parsed = parseQuantity(form.quantityText);
      final quantity = parsed.quantity;
      String? error = parsed.error;
      if (quantity != null && balance != null) {
        error = validateOrder(
          side: form.side,
          symbol: args.symbol,
          quantity: quantity,
          price: ltp,
          balance: balance,
          heldQuantity: held,
        );
      }
      return TicketSummary(
        ltp: ltp,
        quantity: quantity,
        orderValue: quantity == null ? null : Money.orderValue(quantity, ltp),
        balance: balance,
        heldQuantity: held,
        error: form.submitError ?? (form.touched ? error : null),
      );
    });
