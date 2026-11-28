import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'config.dart';
import 'engine.dart';
import 'navigation.dart';

/// Plays an entrance for each child in sequence when first built.
/// Reduced motion shows everything immediately.
class FlowStagger extends StatefulWidget {
  const FlowStagger(
      {super.key,
      required this.children,
      this.effect,
      this.duration = const Duration(milliseconds: 800),
      this.itemFraction = .55,
      this.curve = Curves.easeOutCubic,
      this.direction = Axis.vertical,
      this.crossAxisAlignment = CrossAxisAlignment.center,
      this.mainAxisSize = MainAxisSize.min,
      this.respectReducedMotion = true})
      : assert(itemFraction > 0 && itemFraction <= 1);
  final List<Widget> children;

  /// Defaults to a fade plus a short slide up.
  final FlowEffect? effect;

  /// Total time for the whole sequence.
  final Duration duration;

  /// Share of [duration] each child animates for; the rest is stagger delay.
  final double itemFraction;
  final Curve curve;
  final Axis direction;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;
  final bool respectReducedMotion;

  @override
  State<FlowStagger> createState() => _FlowStaggerState();
}

class _FlowStaggerState extends State<FlowStagger>
    with SingleTickerProviderStateMixin {
  static final _defaultEffect =
      const FlowEffect().fade().slide(from: FlowDirection.down, distance: .25);
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = widget.respectReducedMotion &&
        (MediaQuery.maybeOf(context)?.disableAnimations ?? false);
    if (reduced) {
      _controller.value = 1;
    } else if (!_started) {
      _started = true;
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
    final n = widget.children.length;
    final span = widget.itemFraction;
    final effect = widget.effect ?? _defaultEffect;
    return Flex(
      direction: widget.direction,
      mainAxisSize: widget.mainAxisSize,
      crossAxisAlignment: widget.crossAxisAlignment,
      children: [
        for (var i = 0; i < n; i++)
          effect.build(
              context,
              _controller.drive(CurveTween(
                  curve: Interval(
                      n <= 1 ? 0.0 : i * (1 - span) / (n - 1),
                      math.min(1.0,
                          (n <= 1 ? 0.0 : i * (1 - span) / (n - 1)) + span),
                      curve: widget.curve))),
              widget.children[i]),
      ],
    );
  }
}

/// Animates between children with any Flow Route effect. Give each child a
/// distinct key, as with [AnimatedSwitcher].
class FlowSwitcher extends StatelessWidget {
  const FlowSwitcher(
      {super.key,
      this.child,
      this.transition,
      this.config,
      this.effect,
      this.duration,
      this.reverseDuration});
  final Widget? child;
  final FlowTransition? transition;
  final FlowConfig? config;
  final FlowEffect? effect;
  final Duration? duration, reverseDuration;

  @override
  Widget build(BuildContext context) {
    final resolved = FlowNav.resolve(
        config,
        transition ??
            (config == null && effect == null ? FlowTransition.fade : null),
        duration,
        effect,
        reverseDuration);
    final instant = resolved.isInstant || FlowEngine.reduced(context, resolved);
    return AnimatedSwitcher(
      duration: instant ? Duration.zero : resolved.duration,
      reverseDuration: instant ? Duration.zero : resolved.reverseDuration,
      transitionBuilder: (child, animation) => Builder(
          builder: (context) => FlowEngine.build(
              context, animation, kAlwaysDismissedAnimation, child, resolved)),
      child: child,
    );
  }
}
