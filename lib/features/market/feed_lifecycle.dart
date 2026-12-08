import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'market_providers.dart';

/// Keeps the market feed alive for the whole app and pauses it while the
/// app is in the background (resuming cleanly when it returns).
class FeedLifecycle extends ConsumerStatefulWidget {
  const FeedLifecycle({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<FeedLifecycle> createState() => _FeedLifecycleState();
}

class _FeedLifecycleState extends ConsumerState<FeedLifecycle> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onStateChange: _onStateChange);
  }

  void _onStateChange(AppLifecycleState state) {
    final feed = ref.read(marketFeedProvider);
    switch (state) {
      case AppLifecycleState.resumed:
        feed.resume();
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        feed.pause();
      case AppLifecycleState.inactive:
        // Transient (e.g. a system dialog or app switcher): keep ticking.
        break;
    }
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Watching here keeps the feed and the batched quotes alive app-wide,
    // even while every price-showing screen is off-stage.
    ref.watch(marketFeedProvider);
    ref.watch(quotesProvider.select((_) => null));
    return widget.child;
  }
}
