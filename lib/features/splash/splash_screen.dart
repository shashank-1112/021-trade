import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/brand_logo.dart';
import '../account/account_providers.dart';
import '../shell/home_shell.dart';
import '../watchlist/watchlist_providers.dart';

/// Shows the animated logo while saved data loads, then fades to the app.
///
/// The app appears once both the animation has played and watchlists and
/// the account have loaded (or failed: their screens show the error). With
/// reduced motion on, the finished logo is shown and nothing animates.
class AppStartGate extends ConsumerStatefulWidget {
  const AppStartGate({super.key});

  @override
  ConsumerState<AppStartGate> createState() => _AppStartGateState();
}

class _AppStartGateState extends ConsumerState<AppStartGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: SplashTimeline.duration,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Loading is "done" on data or error; isLoading covers both.
    final dataReady =
        !ref.watch(watchlistsProvider.select((s) => s.isLoading)) &&
        !ref.watch(accountProvider.select((s) => s.isLoading));
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final ready = dataReady && _controller.isCompleted;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          switchInCurve: Curves.easeOut,
          child: ready
              ? const HomeShell(key: ValueKey('home'))
              : SplashScreen(
                  key: const ValueKey('splash'),
                  t: _controller.value,
                  // Only show a progress bar if data is genuinely slow.
                  waiting: _controller.isCompleted && !dataReady,
                ),
        );
      },
    );
  }
}

/// When each part of the logo draws, as fractions of [duration].
abstract final class SplashTimeline {
  static const duration = Duration(milliseconds: 1900);

  static const zero = Interval(0.00, 0.38, curve: Curves.easeInOutCubic);
  static const two = Interval(0.16, 0.54, curve: Curves.easeInOutCubic);
  static const bar = Interval(0.44, 0.62, curve: Curves.easeOutCubic);
  static const arrow = Interval(0.56, 0.84, curve: Curves.easeOutBack);
  static const text = Interval(0.76, 1.00, curve: Curves.easeOut);

  static LogoProgress logoAt(double t) => LogoProgress(
    zero: zero.transform(t),
    two: two.transform(t),
    bar: bar.transform(t),
    // easeOutBack overshoots slightly: the arrow nudges past and settles.
    arrow: arrow.transform(t).clamp(0, 1.04).toDouble(),
  );
}

/// One frame of the launch animation at time [t] (0–1).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, required this.t, this.waiting = false});

  final double t;
  final bool waiting;

  @override
  Widget build(BuildContext context) {
    final text = SplashTimeline.text.transform(t);
    return Scaffold(
      backgroundColor: context.colors.surfaceContainerLow,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandLogo(size: 168, progress: SplashTimeline.logoAt(t)),
            const SizedBox(height: AppSpacing.xxl),
            Opacity(
              opacity: text,
              child: Transform.translate(
                offset: Offset(0, 8 * (1 - text)),
                child: Column(
                  children: [
                    Text(
                      '021 Trade',
                      style: context.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Out of your way. On your side.',
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: context.tradeColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: 96,
              height: 2,
              child: waiting
                  ? LinearProgressIndicator(
                      backgroundColor: context.tradeColors.hairline,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
