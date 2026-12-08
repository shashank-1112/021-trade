import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// How far each part of the logo has been drawn, each from 0 to 1.
@immutable
class LogoProgress {
  const LogoProgress({
    this.zero = 1,
    this.two = 1,
    this.bar = 1,
    this.arrow = 1,
  });

  /// The finished logo.
  static const complete = LogoProgress();

  /// Stroke of the "0", traced clockwise from the top.
  final double zero;

  /// Stroke of the "2": curl, bowl and diagonal.
  final double two;

  /// The "2"'s base bar, wiping in from the left.
  final double bar;

  /// The "1" as an up-arrow: the head rises and the stem grows behind it.
  final double arrow;
}

/// The 021 mark drawn from vectors: "0", "2", and a "1" that is an up-arrow,
/// in a gold gradient. Static by default; pass [progress] to animate.
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 120,
    this.progress = LogoProgress.complete,
  });

  /// Width of the mark; height follows the logo's proportions.
  final double size;
  final LogoProgress progress;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '021',
      image: true,
      child: SizedBox(
        width: size,
        height: size * LogoPainter.aspect,
        child: CustomPaint(painter: LogoPainter(progress)),
      ),
    );
  }
}

/// Paints the mark. Geometry is in the design's own units, traced from the
/// 1254 px master artwork and cropped to the glyphs' bounds.
class LogoPainter extends CustomPainter {
  LogoPainter(this.progress);

  final LogoProgress progress;

  // Crop of the master artwork that holds the glyphs (with a little air).
  static const Rect _art = Rect.fromLTRB(140, 270, 1118, 886);

  /// Height / width of the mark.
  static double get aspect => _art.height / _art.width;

  static const double _stroke = 98;

  // "0": a rounded rectangle traced along its centre line.
  static final RRect _zero = RRect.fromLTRBR(
    203,
    485,
    476,
    824,
    const Radius.circular(102),
  );

  // "2": round terminal, top bowl, then the diagonal into the base bar.
  static final Path _two = Path()
    ..moveTo(588, 524)
    ..cubicTo(612, 495, 650, 484, 690, 484)
    ..lineTo(742, 484)
    ..cubicTo(790, 484, 820, 518, 820, 562)
    ..cubicTo(819, 598, 796, 624, 754, 651)
    ..cubicTo(694, 690, 634, 722, 594, 760)
    ..lineTo(582, 800);

  static final RRect _bar = RRect.fromLTRBR(
    531,
    760,
    906,
    869,
    const Radius.circular(30),
  );

  // "1": stem and a rounded triangular head.
  static const double _stemTop = 400;
  static final RRect _stem = RRect.fromLTRBR(
    943,
    _stemTop,
    1055,
    869,
    const Radius.circular(30),
  );
  static const double _headJoin = 22; // corner rounding of the head
  static final Path _head = Path()
    ..moveTo(995, 302)
    ..lineTo(1084, 402)
    ..lineTo(903, 410)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _art.width;
    canvas
      ..save()
      ..scale(scale)
      ..translate(-_art.left, -_art.top);

    final shader = ui.Gradient.linear(
      const Offset(150, 280),
      const Offset(1100, 880),
      const [AppPalette.logoGoldLight, AppPalette.deepGold],
    );
    final stroke = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    final fill = Paint()
      ..shader = shader
      ..isAntiAlias = true;

    _drawPartial(canvas, Path()..addRRect(_zero), progress.zero, stroke);
    _drawPartial(canvas, _two, progress.two, stroke);

    if (progress.bar > 0) {
      canvas
        ..save()
        ..clipRect(
          Rect.fromLTRB(
            _bar.left,
            _bar.top,
            _bar.left + _bar.width * progress.bar,
            _bar.bottom,
          ),
        )
        ..drawRRect(_bar, fill)
        ..restore();
    }

    if (progress.arrow > 0) {
      // The head travels from the base up to its place; the stem is
      // revealed behind it, so the arrow "rises".
      final travel = (_stem.bottom - _stemTop) * (1 - progress.arrow);
      canvas
        ..save()
        ..clipRect(
          Rect.fromLTRB(
            _stem.left,
            _stemTop + travel,
            _stem.right,
            _stem.bottom,
          ),
        )
        ..drawRRect(_stem, fill)
        ..restore();

      final headPaint = Paint()
        ..shader = shader
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;
      final headEdge = Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = _headJoin * 2
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;
      canvas
        ..save()
        ..translate(0, travel)
        ..drawPath(_head, headPaint)
        ..drawPath(_head, headEdge)
        ..restore();
    }

    canvas.restore();
  }

  /// Draws the first [t] (0–1) of [path]'s length.
  static void _drawPartial(Canvas canvas, Path path, double t, Paint paint) {
    if (t <= 0) return;
    if (t >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    final partial = Path();
    for (final metric in path.computeMetrics()) {
      partial.addPath(metric.extractPath(0, metric.length * t), Offset.zero);
    }
    canvas.drawPath(partial, paint);
  }

  @override
  bool shouldRepaint(LogoPainter old) =>
      old.progress.zero != progress.zero ||
      old.progress.two != progress.two ||
      old.progress.bar != progress.bar ||
      old.progress.arrow != progress.arrow;
}
