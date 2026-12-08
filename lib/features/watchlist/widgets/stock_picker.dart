import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../data/market/instruments.dart';
import '../watchlist_providers.dart';

/// Bottom sheet listing all stocks; tap toggles membership in the list.
Future<void> showStockPicker(BuildContext context, String watchlistId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _StockPicker(watchlistId: watchlistId),
  );
}

class _StockPicker extends ConsumerWidget {
  const _StockPicker({required this.watchlistId});

  final String watchlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final symbols =
        ref.watch(
          watchlistsProvider.select((s) => s.value?.byId(watchlistId)?.symbols),
        ) ??
        const <String>[];
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Text('Add stocks', style: context.textTheme.titleMedium),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: kInstruments.length,
                itemBuilder: (context, i) {
                  final instrument = kInstruments[i];
                  final added = symbols.contains(instrument.symbol);
                  return ListTile(
                    key: ValueKey(instrument.symbol),
                    title: Text(
                      instrument.symbol,
                      style: context.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      instrument.name,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: context.tradeColors.textSecondary,
                      ),
                    ),
                    trailing: Icon(
                      added ? Icons.check_circle : Icons.add_circle_outline,
                      // Deep gold: 3.8:1 on white (gold itself is 2.4:1).
                      color: added
                          ? context.colors.secondary
                          : context.tradeColors.textSecondary,
                      semanticLabel: added ? 'Added' : 'Add',
                    ),
                    onTap: () => ref
                        .read(watchlistsProvider.notifier)
                        .toggleSymbol(watchlistId, instrument.symbol),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
