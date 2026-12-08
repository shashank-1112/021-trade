import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/flash_on_change.dart';
import '../../../data/models/quote.dart';
import '../market_providers.dart';

/// Live last-traded price for [symbol]; the digits pulse green/red on change.
///
/// Watches only `(ltp, direction)` of its own symbol, so it is the only
/// widget in a row that rebuilds and animates on a price tick.
/// Uses [TradeColors.up]/[TradeColors.down] for the pulse.
class LivePrice extends ConsumerWidget {
  const LivePrice(this.symbol, {super.key, this.style});

  final String symbol;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (ltp, direction) = ref.watch(
      quoteProvider(symbol).select((q) => (q.ltp, q.direction)),
    );
    final colors = context.tradeColors;
    final base = (style ?? context.textTheme.titleSmall)!.copyWith(
      fontWeight: style?.fontWeight ?? FontWeight.w600,
    );
    final idle = base.color ?? context.colors.onSurface;
    return RepaintBoundary(
      child: FlashOnChange(
        value: ltp,
        color: switch (direction) {
          TickDirection.up => colors.up,
          TickDirection.down => colors.down,
          TickDirection.flat => null,
        },
        builder: (context, flash, intensity) => Text(
          Fmt.price(ltp),
          style: intensity == 0
              ? base
              : base.copyWith(color: Color.lerp(idle, flash, intensity)),
          textAlign: TextAlign.right,
        ),
      ),
    );
  }
}

/// Live day change for [symbol]: `+12.35 (+0.85%)`, coloured by direction.
class LiveChange extends ConsumerWidget {
  const LiveChange(this.symbol, {super.key, this.style});

  final String symbol;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (change, pct) = ref.watch(
      quoteProvider(symbol).select((q) => (q.change, q.changePct)),
    );
    final base = style ?? context.textTheme.bodySmall;
    return Text(
      '${Fmt.signed(change)} (${Fmt.percent(pct)})',
      style: base?.copyWith(
        color: context.tradeColors.forSign(change.sign),
        // Bold: green/red then meet the 3:1 floor for bold text.
        fontWeight: FontWeight.w700,
      ),
      textAlign: TextAlign.right,
    );
  }
}
