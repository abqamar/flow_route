import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// Shapes used by reveal transitions and [FlowEffect.reveal].
enum FlowReveal {
  circle,
  horizontal,
  vertical,
  ellipse,
  radial,
  diamond,
  blinds,
  splitHorizontal,
  splitVertical,
}

class FlowRevealClipper extends CustomClipper<Path> {
  const FlowRevealClipper(
      this.kind, this.progress, this.origin, this.direction);
  final FlowReveal kind;
  final double progress, direction;
  final Alignment origin;

  static const _blindCount = 6;

  @override
  Path getClip(Size size) {
    final bounds = Offset.zero & size;
    if (progress >= 1) return Path()..addRect(bounds);
    if (progress <= 0) return Path();
    final center = origin.alongSize(size);
    final corners = [
      bounds.topLeft,
      bounds.topRight,
      bounds.bottomLeft,
      bounds.bottomRight
    ];
    final radius = corners.map((p) => (p - center).distance).reduce(math.max);
    switch (kind) {
      case FlowReveal.circle:
        return Path()
          ..addOval(Rect.fromCircle(center: center, radius: radius * progress));
      case FlowReveal.horizontal:
        return Path()
          ..addRect(Rect.fromLTWH(
              direction > 0 ? 0 : size.width * (1 - progress),
              0,
              size.width * progress,
              size.height));
      case FlowReveal.vertical:
        return Path()
          ..addRect(Rect.fromLTWH(0, 0, size.width, size.height * progress));
      case FlowReveal.ellipse:
        return Path()
          ..addOval(Rect.fromCenter(
              center: center,
              width: radius * 2 * progress,
              height: radius * 2 * math.min(1, progress * 2)));
      case FlowReveal.radial:
        return Path()
          ..moveTo(center.dx, center.dy)
          ..arcTo(Rect.fromCircle(center: center, radius: radius), -math.pi / 2,
              2 * math.pi * progress * direction, false)
          ..close();
      case FlowReveal.diamond:
        final reach = corners
                .map((p) => (p.dx - center.dx).abs() + (p.dy - center.dy).abs())
                .reduce(math.max) *
            progress;
        return Path()
          ..moveTo(center.dx, center.dy - reach)
          ..lineTo(center.dx + reach, center.dy)
          ..lineTo(center.dx, center.dy + reach)
          ..lineTo(center.dx - reach, center.dy)
          ..close();
      case FlowReveal.blinds:
        final strip = size.height / _blindCount;
        final path = Path();
        for (var i = 0; i < _blindCount; i++) {
          path.addRect(
              Rect.fromLTWH(0, i * strip, size.width, strip * progress));
        }
        return path;
      case FlowReveal.splitHorizontal:
        return Path()
          ..addRect(Rect.fromCenter(
              center: bounds.center,
              width: size.width * progress,
              height: size.height));
      case FlowReveal.splitVertical:
        return Path()
          ..addRect(Rect.fromCenter(
              center: bounds.center,
              width: size.width,
              height: size.height * progress));
    }
  }

  @override
  bool shouldReclip(FlowRevealClipper old) =>
      old.kind != kind ||
      old.progress != progress ||
      old.origin != origin ||
      old.direction != direction;
}
