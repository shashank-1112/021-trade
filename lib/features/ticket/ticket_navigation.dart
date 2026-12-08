import 'package:flutter/material.dart';

import '../../data/models/order.dart';
import 'order_history_screen.dart';
import 'ticket_screen.dart';

/// Opens the Buy/Sell ticket pre-filled with [symbol].
void openTicket(
  BuildContext context,
  String symbol, {
  OrderSide side = OrderSide.buy,
}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TicketScreen(symbol: symbol, initialSide: side),
    ),
  );
}

void openOrderHistory(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const OrderHistoryScreen()));
}
