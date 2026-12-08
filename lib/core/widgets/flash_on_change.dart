import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Paints a brief background flash behind [child] whenever [value] changes.
///
/// Only this widget's subtree animates; the [child] is built once per value
/// and reused across animation frames.
class FlashOnChange extends StatefulWidget {
  const FlashOnChange({
    super.key,
    required this.value,
    required this.color,
    required this.child,
  });

  /// When this changes (by `==`), the flash restarts.
  final Object value;

  /// Flash colour for the current change; null means no flash.
  final Color? color;
  final Widget child;

  @override
  State<FlashOnChange> createState() => _FlashOnChangeState();
}

class _FlashOnChangeState extends State<FlashOnChange>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.flash,
    value: 1, // start "faded out": no flash on first build
  );
  Color _flashColor = const Color(0x00000000);

  @override
  void didUpdateWidget(FlashOnChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    final color = widget.color;
    if (widget.value != oldWidget.value && color != null) {
      _flashColor = color;
      _controller.forward(from: 0);
    }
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
      child: widget.child,
      builder: (context, child) {
        final fade = Curves.easeOut.transform(_controller.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: _flashColor.withValues(alpha: _flashColor.a * (1 - fade)),
            borderRadius: BorderRadius.circular(AppRadii.sm / 2),
          ),
          child: child,
        );
      },
    );
  }
}
