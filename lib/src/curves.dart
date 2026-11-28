import 'dart:math' as math;
import 'package:flutter/animation.dart';

/// Damped-spring curve. Overshoots 1 before settling; use it as a
/// [FlowConfig.curve] or through [FlowEffect.spring].
class FlowSpring extends Curve {
  const FlowSpring({this.damping = 6, this.frequency = 10})
      : assert(damping > 0),
        assert(frequency > 0);

  /// Higher values settle faster.
  final double damping;

  /// Oscillation speed in radians per unit of progress.
  final double frequency;

  @override
  double transformInternal(double t) =>
      1 - math.exp(-damping * t) * math.cos(frequency * t);
}
