import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Builds [child]-like content tinted by a short colour pulse.
///
/// [intensity] goes from 1 (full [flashColor]) to 0 (idle) over the pulse.
typedef FlashBuilder =
    Widget Function(BuildContext context, Color flashColor, double intensity);

/// Briefly tints its content whenever [value] changes, then fades back.
///
/// Used for live prices: the digits themselves turn green or red and settle
/// back to ink, rather than flashing a background block. Calm enough for
/// 10+ updates a second. Skipped entirely when the platform asks for reduced
/// motion. Only this widget rebuilds during the pulse.
class FlashOnChange extends StatefulWidget {
  const FlashOnChange({
    super.key,
    required this.value,
    required this.color,
    required this.builder,
  });

  /// When this changes (by `==`), the pulse restarts.
  final Object value;

  /// Pulse colour for the current change; null means no pulse.
  final Color? color;
  final FlashBuilder builder;

  @override
  State<FlashOnChange> createState() => _FlashOnChangeState();
}

class _FlashOnChangeState extends State<FlashOnChange>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.flash,
    value: 1, // idle: no pulse on first build
  );

  // Hold the colour for the first third, then ease back to ink.
  static const _fade = Interval(0.3, 1, curve: Curves.easeOut);
  Color _flashColor = const Color(0x00000000);

  @override
  void didUpdateWidget(FlashOnChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    final color = widget.color;
    if (widget.value == oldWidget.value || color == null) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _flashColor = color;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => widget.builder(
        context,
        _flashColor,
        1 - _fade.transform(_controller.value),
      ),
    );
  }
}
