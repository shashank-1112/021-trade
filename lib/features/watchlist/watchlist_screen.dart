import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/state_views.dart';
import '../../data/market/instruments.dart';
import '../market/market_screen.dart' show OpenTicket;
import '../market/widgets/quote_cells.dart';
import 'watchlist_providers.dart';
import 'widgets/name_dialog.dart';
import 'widgets/stock_picker.dart';

class WatchlistScreen extends ConsumerWidget {
  const WatchlistScreen({super.key, required this.onOpenTicket});

  final OpenTicket onOpenTicket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only loading/error/"has lists" matter here; list contents are watched
    // further down so edits do not rebuild the whole screen.
    final status = ref.watch(
      watchlistsProvider.select(
        (s) => switch (s) {
          AsyncData(:final value) =>
            value.lists.isEmpty ? _Status.empty : _Status.data,
          AsyncError() => _Status.error,
          _ => _Status.loading,
        },
      ),
    );
    return switch (status) {
      _Status.loading => const LoadingView(),
      _Status.error => ErrorView(
        message: 'Your watchlists could not be loaded.',
        onRetry: () => ref.invalidate(watchlistsProvider),
      ),
      _Status.empty => EmptyView(
        icon: Icons.bookmark_border,
        title: 'No watchlists',
        message: 'Create a watchlist to follow stocks you care about.',
        action: FilledButton.tonal(
          onPressed: () => _createWatchlist(context, ref),
          child: const Text('Create watchlist'),
        ),
      ),
      _Status.data => Column(
        children: [
          _WatchlistTabs(onCreate: () => _createWatchlist(context, ref)),
          const Divider(),
          Expanded(child: _SelectedWatchlist(onOpenTicket: onOpenTicket)),
        ],
      ),
    };
  }
}

enum _Status { loading, error, empty, data }

Future<void> _createWatchlist(BuildContext context, WidgetRef ref) {
  return showWatchlistNameDialog(
    context,
    title: 'New watchlist',
    action: 'Create',
    onSubmit: ref.read(watchlistsProvider.notifier).create,
  );
}

/// Horizontal row of watchlist chips, a "+" to create, and a menu for the
/// selected list.
class _WatchlistTabs extends ConsumerWidget {
  const _WatchlistTabs({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(watchlistsProvider).requireValue;
    final notifier = ref.read(watchlistsProvider.notifier);
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              itemCount: state.lists.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, i) {
                final list = state.lists[i];
                return ChoiceChip(
                  key: ValueKey(list.id),
                  label: Text(list.name),
                  selected: list.id == state.selectedId,
                  onSelected: (_) => notifier.select(list.id),
                );
              },
            ),
          ),
          IconButton(
            tooltip: 'New watchlist',
            icon: const Icon(Icons.add),
            onPressed: onCreate,
          ),
          PopupMenuButton<_ListAction>(
            tooltip: 'Watchlist options',
            icon: const Icon(Icons.more_horiz),
            onSelected: (action) {
              final selected = state.selected;
              if (selected == null) return;
              switch (action) {
                case _ListAction.rename:
                  showWatchlistNameDialog(
                    context,
                    title: 'Rename watchlist',
                    action: 'Save',
                    initial: selected.name,
                    onSubmit: (name) => notifier.rename(selected.id, name),
                  );
                case _ListAction.delete:
                  _confirmDelete(context, ref, selected.id, selected.name);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: _ListAction.rename, child: Text('Rename')),
              PopupMenuItem(value: _ListAction.delete, child: Text('Delete')),
            ],
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    String id,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete watchlist?'),
        content: Text(
          '"$name" will be removed. Your holdings are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) ref.read(watchlistsProvider.notifier).delete(id);
  }
}

enum _ListAction { rename, delete }

/// The selected watchlist's stocks: drag to reorder, swipe to remove.
class _SelectedWatchlist extends ConsumerWidget {
  const _SelectedWatchlist({required this.onOpenTicket});

  final OpenTicket onOpenTicket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(watchlistsProvider.select((s) => s.value?.selected));
    if (list == null) return const SizedBox.shrink();
    final notifier = ref.read(watchlistsProvider.notifier);

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.sm,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${list.symbols.length} '
              '${list.symbols.length == 1 ? 'stock' : 'stocks'}',
              style: context.textTheme.labelMedium?.copyWith(
                color: context.tradeColors.textSecondary,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () => showStockPicker(context, list.id),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add stocks'),
          ),
        ],
      ),
    );

    if (list.symbols.isEmpty) {
      return Column(
        children: [
          header,
          Expanded(
            child: EmptyView(
              icon: Icons.playlist_add,
              title: 'This watchlist is empty',
              message: 'Add stocks to see their live prices here.',
              action: FilledButton.tonal(
                onPressed: () => showStockPicker(context, list.id),
                child: const Text('Add stocks'),
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        header,
        Expanded(
          child: ReorderableListView.builder(
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            itemCount: list.symbols.length,
            onReorder: (from, to) => notifier.reorder(list.id, from, to),
            proxyDecorator: (child, _, _) =>
                Material(color: context.tradeColors.goldTint, child: child),
            itemBuilder: (context, index) {
              final symbol = list.symbols[index];
              // Keyed by symbol so a row's live price always follows its
              // stock through reorders and removals.
              return Dismissible(
                key: ValueKey(symbol),
                direction: DismissDirection.endToStart,
                background: _RemoveBackground(),
                onDismissed: (_) {
                  final messenger = ScaffoldMessenger.of(context);
                  notifier.removeSymbol(list.id, symbol);
                  messenger
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text('$symbol removed from ${list.name}'),
                        action: SnackBarAction(
                          label: 'Undo',
                          onPressed: () =>
                              notifier.restoreSymbol(list.id, symbol, index),
                        ),
                      ),
                    );
                },
                child: _WatchlistRow(
                  symbol: symbol,
                  index: index,
                  onTap: () => onOpenTicket(context, symbol),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RemoveBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.tradeColors.goldTint,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(right: AppSpacing.xl),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.delete_outline, color: context.colors.secondary),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Remove',
                style: context.textTheme.labelLarge?.copyWith(
                  color: context.colors.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WatchlistRow extends StatelessWidget {
  const _WatchlistRow({
    required this.symbol,
    required this.index,
    required this.onTap,
  });

  final String symbol;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Material(
        color: context.colors.surface,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  0,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    ReorderableDragStartListener(
                      index: index,
                      // 48dp target: the visible glyph is small, the grip is not.
                      child: SizedBox.square(
                        dimension: 48,
                        child: Icon(
                          Icons.drag_indicator,
                          size: 20,
                          color: context.tradeColors.textSecondary,
                          semanticLabel: 'Reorder $symbol',
                        ),
                      ),
                    ),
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
                            instrumentFor(symbol)?.name ?? '',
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
            ),
            // Same inset hairline as the Market list.
            const Divider(indent: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
