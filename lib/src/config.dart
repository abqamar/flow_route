import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/widgets.dart';
import 'curves.dart';
import 'reveal.dart';

/// Built-in effects. Left/right/top/bottom describe travel direction.
enum FlowTransition {
  none,
  fade,
  left,
  right,
  top,
  bottom,
  slideFade,
  zoomIn,
  zoomOut,
  zoomFade,
  rotate,
  rotateFade,
  flip,
  flipVertical,
  cube,
  blurFade,
  circularReveal,
  diagonal,
  bounce,
  elastic,
  slideFadeRight,
  slideFadeUp,
  slideFadeDown,
  diagonalUp,
  diagonalLeft,
  diagonalDownLeft,
  shrink,
  spin,
  swing,
  door,
  fold,
  perspective,
  horizontalWipe,
  verticalWipe,
  iris,
  radialWipe,
  parallax,
  sharedAxisX,
  sharedAxisY,
  sharedAxisZ,
  fadeThrough,
  bottomSheet,
  cover,
  push,
  crossFade,
  ripple,
  cardFlip,
  cubeVertical,
  blurZoom,
  slideScale,
  slideBlur,
  diamondReveal,
  cornerReveal,
  blinds,
  splitHorizontal,
  splitVertical,
  carousel,
  stackedCards,
  tilt,
  springIn,
  drop,
  unfold,
  fadeScaleThrough,
  fadeSlideThrough,
}

enum FlowDirection { left, right, up, down, start, end }

typedef FlowBuilder = Widget Function(
  BuildContext context,
  Animation<double> animation,
  Widget child,
);

/// Immutable composition. Effects are applied in the order appended.
class FlowEffect {
  const FlowEffect() : _builders = const [];
  FlowEffect._(List<FlowBuilder> builders)
      : _builders = List.unmodifiable(builders);
  final List<FlowBuilder> _builders;

  FlowEffect custom(FlowBuilder builder) =>
      FlowEffect._([..._builders, builder]);

  FlowEffect fade({double from = 0}) {
    if (!from.isFinite || from < 0 || from > 1) {
      throw RangeError.value(
          from, 'from', 'Expected an opacity between 0 and 1.');
    }
    return custom((context, a, child) => FadeTransition(
        opacity: a.drive(Tween<double>(begin: from, end: 1)
            .chain(CurveTween(curve: const _ClampCurve()))),
        child: child));
  }

  FlowEffect slide(
      {FlowDirection from = FlowDirection.end, double distance = 1}) {
    if (!distance.isFinite || distance < 0) throw ArgumentError.value(distance);
    return custom((context, a, child) {
      final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
      final offset = switch (from) {
        FlowDirection.left => Offset(-distance, 0),
        FlowDirection.right => Offset(distance, 0),
        FlowDirection.up => Offset(0, -distance),
        FlowDirection.down => Offset(0, distance),
        FlowDirection.start => Offset(rtl ? distance : -distance, 0),
        FlowDirection.end => Offset(rtl ? -distance : distance, 0),
      };
      return SlideTransition(
          position: a.drive(Tween(begin: offset, end: Offset.zero)),
          child: child);
    });
  }

  FlowEffect scale(
      {double from = .85, Alignment alignment = Alignment.center}) {
    if (!from.isFinite || from <= 0) throw ArgumentError.value(from);
    return custom((context, a, child) => ScaleTransition(
        scale: a.drive(Tween<double>(begin: from, end: 1)),
        alignment: alignment,
        child: child));
  }

  FlowEffect rotate({double turns = -.1}) {
    if (!turns.isFinite) throw ArgumentError.value(turns);
    return custom((context, a, child) => RotationTransition(
        turns: a.drive(Tween<double>(begin: turns, end: 0)), child: child));
  }

  FlowEffect blur({double from = 8}) {
    if (!from.isFinite || from < 0 || from > 30) {
      throw ArgumentError.value(from);
    }
    return custom((context, a, child) =>
        FlowBlur(animation: a, sigma: from, child: child));
  }

  /// Skews the child; [x] and [y] are radians at the start of the entrance.
  FlowEffect skew({double x = .2, double y = 0}) {
    if (!x.isFinite || !y.isFinite) throw ArgumentError('Skew must be finite.');
    return custom((context, a, child) => AnimatedBuilder(
        animation: a,
        child: child,
        builder: (context, child) {
          final r = 1 - a.value;
          return Transform(
              alignment: Alignment.center,
              transform: Matrix4.skew(x * r, y * r),
              child: child);
        }));
  }

  /// 3D flip around [axis]; [turns] is the starting rotation in turns.
  FlowEffect flip({Axis axis = Axis.horizontal, double turns = .25}) {
    if (!turns.isFinite) throw ArgumentError.value(turns);
    return custom((context, a, child) => AnimatedBuilder(
        animation: a,
        child: child,
        builder: (context, child) {
          final angle = turns * 2 * math.pi * (1 - a.value);
          final m = Matrix4.identity()..setEntry(3, 2, .001);
          if (axis == Axis.horizontal) {
            m.rotateY(angle);
          } else {
            m.rotateX(angle);
          }
          return Transform(
              alignment: Alignment.center, transform: m, child: child);
        }));
  }

  /// Offsets the child by logical pixels at the start of the entrance.
  FlowEffect translate({double dx = 0, double dy = 0}) {
    if (!dx.isFinite || !dy.isFinite) {
      throw ArgumentError('Offset must be finite.');
    }
    return custom((context, a, child) => AnimatedBuilder(
        animation: a,
        child: child,
        builder: (context, child) => Transform.translate(
            offset: Offset(dx * (1 - a.value), dy * (1 - a.value)),
            child: child)));
  }

  /// Clips the child with a growing [kind] shape.
  FlowEffect reveal(
      {FlowReveal kind = FlowReveal.circle,
      Alignment origin = Alignment.center}) {
    if (!origin.x.isFinite || !origin.y.isFinite) {
      throw ArgumentError('Origin must be finite.');
    }
    return custom((context, a, child) {
      final direction =
          Directionality.maybeOf(context) == TextDirection.rtl ? -1.0 : 1.0;
      return AnimatedBuilder(
          animation: a,
          child: child,
          builder: (context, child) => ClipPath(
              clipper: FlowRevealClipper(
                  kind, a.value.clamp(0.0, 1.0).toDouble(), origin, direction),
              child: child));
    });
  }

  /// Scales in with a damped spring that overshoots before settling.
  FlowEffect spring(
      {double from = .8, double damping = 6, double frequency = 10}) {
    if (!from.isFinite || from <= 0 || !(damping > 0) || !(frequency > 0)) {
      throw ArgumentError('Spring values must be finite and positive.');
    }
    final curve = FlowSpring(damping: damping, frequency: frequency);
    return custom((context, a, child) => ScaleTransition(
        scale: a.drive(
            Tween<double>(begin: from, end: 1).chain(CurveTween(curve: curve))),
        child: child));
  }

  /// Fades a [color] overlay (its own alpha is ignored) out as the child arrives. Useful for [FlowConfig.outgoing].
  FlowEffect dim(
      {double opacity = .35, Color color = const Color(0xff000000)}) {
    if (!opacity.isFinite || opacity < 0 || opacity > 1) {
      throw RangeError.value(
          opacity, 'opacity', 'Expected an opacity between 0 and 1.');
    }
    return custom(
        (context, a, child) => Stack(fit: StackFit.passthrough, children: [
              child,
              Positioned.fill(
                  child: IgnorePointer(
                      child: AnimatedBuilder(
                          animation: a,
                          builder: (context, _) => ColoredBox(
                              color: color.withAlpha((255 *
                                      opacity *
                                      (1 - a.value.clamp(0.0, 1.0).toDouble()))
                                  .round()))))),
            ]));
  }

  /// Runs [effect] only between [begin] and [end] (0–1) of the progress,
  /// so effects can be sequenced inside one chain.
  FlowEffect interval(double begin, double end, FlowEffect effect) {
    if (!(begin >= 0 && end <= 1 && begin < end)) {
      throw ArgumentError('Expected 0 <= begin < end <= 1.');
    }
    return custom((context, a, child) => effect.build(
        context, a.drive(CurveTween(curve: Interval(begin, end))), child));
  }

  Widget build(
      BuildContext context, Animation<double> animation, Widget child) {
    for (final builder in _builders) {
      child = builder(context, animation, child);
    }
    return child;
  }
}

class _ClampCurve extends Curve {
  const _ClampCurve();
  @override
  double transformInternal(double t) => t.clamp(0.0, 1.0).toDouble();
  @override
  double transform(double t) => t.clamp(0.0, 1.0).toDouble();
}

/// Blur is removed entirely at the settled endpoint.
class FlowBlur extends StatelessWidget {
  const FlowBlur(
      {super.key,
      required this.animation,
      required this.sigma,
      required this.child});
  final Animation<double> animation;
  final double sigma;
  final Widget child;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final value = sigma * (1 - animation.value.clamp(0.0, 1.0).toDouble());
        return ImageFiltered(
            enabled: value > .01,
            imageFilter: ImageFilter.blur(sigmaX: value, sigmaY: value),
            child: child);
      });
}

/// Per-route settings. [outgoing] animates the previous FlowRoute.
class FlowConfig {
  const FlowConfig(
      {this.transition = FlowTransition.slideFade,
      this.duration = const Duration(milliseconds: 350),
      this.reverseDuration = const Duration(milliseconds: 250),
      this.curve = Curves.easeOutCubic,
      this.reverseCurve,
      this.respectReducedMotion = true,
      this.respectTextDirection = true,
      this.effect,
      this.outgoing,
      this.revealOrigin = Alignment.center,
      this.animatePrevious = true});
  final FlowTransition transition;
  final Duration duration, reverseDuration;
  final Curve curve;
  final Curve? reverseCurve;
  final bool respectReducedMotion, respectTextDirection, animatePrevious;
  final FlowEffect? effect, outgoing;
  final Alignment revealOrigin;

  bool get isInstant => transition == FlowTransition.none && effect == null;

  FlowConfig copyWith(
          {FlowTransition? transition,
          Duration? duration,
          Duration? reverseDuration,
          Curve? curve,
          Curve? reverseCurve,
          bool? respectReducedMotion,
          bool? respectTextDirection,
          bool? animatePrevious,
          FlowEffect? effect,
          FlowEffect? outgoing,
          Alignment? revealOrigin,
          bool clearEffect = false,
          bool clearOutgoing = false}) =>
      FlowConfig(
          transition: transition ?? this.transition,
          duration: duration ?? this.duration,
          reverseDuration: reverseDuration ?? this.reverseDuration,
          curve: curve ?? this.curve,
          reverseCurve: reverseCurve ?? this.reverseCurve,
          respectReducedMotion:
              respectReducedMotion ?? this.respectReducedMotion,
          respectTextDirection:
              respectTextDirection ?? this.respectTextDirection,
          animatePrevious: animatePrevious ?? this.animatePrevious,
          effect: clearEffect ? null : effect ?? this.effect,
          outgoing: clearOutgoing ? null : outgoing ?? this.outgoing,
          revealOrigin: revealOrigin ?? this.revealOrigin);

  void validate() {
    if (duration.isNegative || reverseDuration.isNegative) {
      throw ArgumentError('Transition durations must not be negative.');
    }
    if (!revealOrigin.x.isFinite || !revealOrigin.y.isFinite) {
      throw ArgumentError('Reveal origin must be finite.');
    }
  }
}
