import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'config.dart';
import 'curves.dart';
import 'reveal.dart';

/// Stateless animation rendering shared by routes and preview widgets.
abstract final class FlowEngine {
  static bool reduced(BuildContext context, FlowConfig config) =>
      config.respectReducedMotion &&
      (MediaQuery.maybeOf(context)?.disableAnimations ?? false);

  static Widget build(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child, FlowConfig config) {
    if (reduced(context, config) || config.isInstant) return child;
    return _FlowLayer(animation: animation, config: config, child: child);
  }

  static Widget previous(BuildContext context, Animation<double> animation,
      Widget child, FlowConfig config) {
    if (reduced(context, config) ||
        config.isInstant ||
        !config.animatePrevious) {
      return child;
    }
    return _FlowLayer(
        animation: animation, config: config, outgoing: true, child: child);
  }
}

class _FlowLayer extends StatelessWidget {
  const _FlowLayer(
      {required this.animation,
      required this.config,
      required this.child,
      this.outgoing = false});
  final Animation<double> animation;
  final FlowConfig config;
  final Widget child;
  final bool outgoing;

  @override
  Widget build(BuildContext context) {
    final direction = config.respectTextDirection &&
            Directionality.maybeOf(context) == TextDirection.rtl
        ? -1.0
        : 1.0;
    final custom = outgoing ? config.outgoing : config.effect;
    if (custom != null) {
      final curved = animation
          .drive(CurveTween(curve: _DirectionalCurve(animation, config)));
      return custom.build(
          context, outgoing ? ReverseAnimation(curved) : curved, child);
    }
    return AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final raw = animation.value.clamp(0.0, 1.0).toDouble();
          final reverse = animation.status == AnimationStatus.reverse;
          final curve =
              reverse ? config.reverseCurve ?? config.curve : config.curve;
          final p = curve.transform(raw);
          final q = p.clamp(0.0, 1.0).toDouble();
          if (outgoing) return _outgoing(child!, p, q, direction);
          return _incoming(child!, p, q, raw, direction);
        });
  }

  Widget _incoming(Widget child, double p, double q, double raw, double d) {
    final r = 1 - p;
    Widget fade(Widget w, [double? opacity]) =>
        Opacity(opacity: (opacity ?? q).clamp(0.0, 1.0).toDouble(), child: w);
    Widget move(double x, double y, [Widget? w]) => FractionalTranslation(
        translation: Offset(x * r, y * r), child: w ?? child);
    Widget scale(double start, [Widget? w]) => Transform.scale(
        scale: math.max(.001, 1 + (start - 1) * r), child: w ?? child);
    Widget rotate(double turns, [Widget? w]) =>
        Transform.rotate(angle: turns * 2 * math.pi * r, child: w ?? child);
    Widget reveal(FlowReveal kind, [Alignment? origin]) => ClipPath(
        clipper: FlowRevealClipper(kind, q, origin ?? config.revealOrigin, d),
        child: child);
    Widget perspective(double x, double y, Alignment alignment, [Widget? w]) =>
        _perspective(w ?? child, x * (1 - q), y * (1 - q), alignment);
    switch (config.transition) {
      case FlowTransition.none:
        return child;
      case FlowTransition.fade:
      case FlowTransition.crossFade:
        return fade(child);
      case FlowTransition.left:
        return move(d, 0);
      case FlowTransition.right:
        return move(-d, 0);
      case FlowTransition.top:
        return move(0, 1);
      case FlowTransition.bottom:
        return move(0, -1);
      case FlowTransition.slideFade:
        return fade(move(.18 * d, 0));
      case FlowTransition.slideFadeRight:
        return fade(move(-.18 * d, 0));
      case FlowTransition.slideFadeUp:
        return fade(move(0, .18));
      case FlowTransition.slideFadeDown:
        return fade(move(0, -.18));
      case FlowTransition.diagonal:
        return move(d, 1);
      case FlowTransition.diagonalUp:
        return move(d, -1);
      case FlowTransition.diagonalLeft:
        return move(-d, 1);
      case FlowTransition.diagonalDownLeft:
        return move(-d, -1);
      case FlowTransition.zoomIn:
        return scale(.65);
      case FlowTransition.zoomOut:
        return scale(1.3);
      case FlowTransition.zoomFade:
        return fade(scale(.8));
      case FlowTransition.shrink:
        return fade(scale(1.18));
      case FlowTransition.rotate:
        return rotate(-.15 * d);
      case FlowTransition.rotateFade:
        return fade(rotate(-.12 * d, scale(.8)));
      case FlowTransition.spin:
        return fade(rotate(-d, scale(.65)));
      case FlowTransition.swing:
        return fade(Transform.rotate(
            angle: -.3 * d * r, alignment: Alignment.topCenter, child: child));
      case FlowTransition.flip:
        return perspective(0, -math.pi / 2 * d, Alignment.center);
      case FlowTransition.flipVertical:
        return perspective(math.pi / 2, 0, Alignment.center);
      case FlowTransition.cube:
        return move(d, 0, perspective(0, -math.pi / 2 * d, Alignment(-d, 0)));
      case FlowTransition.cubeVertical:
        return move(0, 1, perspective(math.pi / 2, 0, Alignment.topCenter));
      case FlowTransition.door:
        return perspective(0, -math.pi / 2 * d, Alignment(-d, 0));
      case FlowTransition.fold:
        return perspective(math.pi / 2, 0, Alignment.topCenter);
      case FlowTransition.perspective:
        return fade(perspective(.45, -.55 * d, Alignment.center, scale(.8)));
      case FlowTransition.cardFlip:
        return fade(
            perspective(0, -math.pi / 2 * d, Alignment.center, scale(.9)));
      case FlowTransition.blurFade:
        return fade(FlowBlur(
            animation: AlwaysStoppedAnimation(q), sigma: 12, child: child));
      case FlowTransition.blurZoom:
        return fade(scale(
            .9,
            FlowBlur(
                animation: AlwaysStoppedAnimation(q),
                sigma: 10,
                child: child)));
      case FlowTransition.circularReveal:
        return reveal(FlowReveal.circle);
      case FlowTransition.horizontalWipe:
        return reveal(FlowReveal.horizontal);
      case FlowTransition.verticalWipe:
        return reveal(FlowReveal.vertical);
      case FlowTransition.iris:
        return reveal(FlowReveal.ellipse);
      case FlowTransition.radialWipe:
        return reveal(FlowReveal.radial);
      case FlowTransition.ripple:
        return fade(reveal(FlowReveal.circle));
      case FlowTransition.bounce:
        return Transform.scale(
            scale: .7 + .3 * Curves.bounceOut.transform(q), child: child);
      case FlowTransition.elastic:
        return Transform.scale(
            scale: .8 + .2 * Curves.elasticOut.transform(q), child: child);
      case FlowTransition.parallax:
      case FlowTransition.push:
        return move(d, 0);
      case FlowTransition.sharedAxisX:
        return fade(move(.28 * d, 0));
      case FlowTransition.sharedAxisY:
        return fade(move(0, .28));
      case FlowTransition.sharedAxisZ:
        return fade(scale(.85));
      case FlowTransition.fadeThrough:
        return fade(scale(.92), ((q - .35) / .65));
      case FlowTransition.bottomSheet:
        return move(0, 1);
      case FlowTransition.cover:
        return move(0, 1, scale(.98));
      case FlowTransition.slideScale:
        return fade(scale(.88, move(.3 * d, 0)));
      case FlowTransition.slideBlur:
        return fade(move(
            .15 * d,
            0,
            FlowBlur(
                animation: AlwaysStoppedAnimation(q), sigma: 8, child: child)));
      case FlowTransition.diamondReveal:
        return reveal(FlowReveal.diamond);
      case FlowTransition.cornerReveal:
        return reveal(FlowReveal.circle, Alignment(-d, -1));
      case FlowTransition.blinds:
        return reveal(FlowReveal.blinds);
      case FlowTransition.splitHorizontal:
        return reveal(FlowReveal.splitHorizontal);
      case FlowTransition.splitVertical:
        return reveal(FlowReveal.splitVertical);
      case FlowTransition.carousel:
        return fade(move(
            .5 * d, 0, perspective(0, -.6 * d, Alignment(-d, 0), scale(.85))));
      case FlowTransition.stackedCards:
        return fade(move(0, .6, perspective(.3, 0, Alignment.bottomCenter)));
      case FlowTransition.tilt:
        return fade(move(
            0,
            .35,
            Transform.rotate(
                angle: .12 * d * r,
                alignment: Alignment(-d, 1),
                child: child)));
      case FlowTransition.springIn:
        final k = 1 - const FlowSpring().transform(q);
        return fade(FractionalTranslation(
            translation: Offset(0, .2 * k),
            child: Transform.scale(
                scale: math.max(.001, 1 - .4 * k), child: child)));
      case FlowTransition.drop:
        return FractionalTranslation(
            translation: Offset(0, -(1 - Curves.bounceOut.transform(q))),
            child: child);
      case FlowTransition.unfold:
        return fade(Transform(
            alignment: Alignment.topCenter,
            transform: Matrix4.diagonal3Values(1, math.max(.001, q), 1),
            child: child));
      case FlowTransition.fadeScaleThrough:
        return fade(scale(.8), (q - .3) / .7);
      case FlowTransition.fadeSlideThrough:
        return fade(move(0, .1), (q - .35) / .65);
    }
  }

  Widget _outgoing(Widget child, double p, double q, double d) {
    Widget move(double x, double y, [Widget? w]) => FractionalTranslation(
        translation: Offset(x * p, y * p), child: w ?? child);
    Widget fade(double opacity, [Widget? w]) =>
        Opacity(opacity: opacity.clamp(0.0, 1.0).toDouble(), child: w ?? child);
    Widget scale(double end, [Widget? w]) =>
        Transform.scale(scale: 1 + (end - 1) * q, child: w ?? child);
    Widget blur(double sigma, [Widget? w]) => FlowBlur(
        animation: AlwaysStoppedAnimation(1 - q),
        sigma: sigma,
        child: w ?? child);
    switch (config.transition) {
      case FlowTransition.none:
      case FlowTransition.fade:
        return child;
      case FlowTransition.cube:
        return move(-d, 0,
            _perspective(child, 0, math.pi / 2 * d * q, Alignment(d, 0)));
      case FlowTransition.cubeVertical:
        return move(0, -1,
            _perspective(child, -math.pi / 2 * q, 0, Alignment.bottomCenter));
      case FlowTransition.push:
        return move(-d, 0);
      case FlowTransition.parallax:
        return move(-.28 * d, 0, scale(.96));
      case FlowTransition.sharedAxisX:
        return fade(1 - q, move(-.28 * d, 0));
      case FlowTransition.sharedAxisY:
        return fade(1 - q, move(0, -.28));
      case FlowTransition.sharedAxisZ:
        return fade(1 - q, scale(1.12));
      case FlowTransition.fadeThrough:
        return fade(1 - q / .35);
      case FlowTransition.crossFade:
        return fade(1 - q);
      case FlowTransition.flip:
      case FlowTransition.cardFlip:
        return fade(1 - q,
            _perspective(child, 0, math.pi / 2 * d * q, Alignment.center));
      case FlowTransition.flipVertical:
        return fade(
            1 - q, _perspective(child, -math.pi / 2 * q, 0, Alignment.center));
      case FlowTransition.cover:
        return scale(.94);
      case FlowTransition.left:
        return move(-.3 * d, 0);
      case FlowTransition.right:
        return move(.3 * d, 0);
      case FlowTransition.top:
        return move(0, -.3);
      case FlowTransition.bottom:
        return move(0, .3);
      case FlowTransition.slideFade:
        return fade(1 - .4 * q, move(-.1 * d, 0));
      case FlowTransition.slideFadeRight:
        return fade(1 - .4 * q, move(.1 * d, 0));
      case FlowTransition.slideFadeUp:
        return fade(1 - .4 * q, move(0, -.1));
      case FlowTransition.slideFadeDown:
        return fade(1 - .4 * q, move(0, .1));
      case FlowTransition.diagonal:
        return move(-.3 * d, -.3);
      case FlowTransition.diagonalUp:
        return move(-.3 * d, .3);
      case FlowTransition.diagonalLeft:
        return move(.3 * d, -.3);
      case FlowTransition.diagonalDownLeft:
        return move(.3 * d, .3);
      case FlowTransition.slideScale:
        return fade(1 - .4 * q, move(-.15 * d, 0, scale(.94)));
      case FlowTransition.slideBlur:
        return fade(1 - .4 * q, move(-.1 * d, 0, blur(6)));
      case FlowTransition.carousel:
        return fade(
            1 - .5 * q,
            move(-.5 * d, 0,
                _perspective(scale(.85), 0, .6 * d * q, Alignment(d, 0))));
      case FlowTransition.zoomIn:
      case FlowTransition.zoomOut:
      case FlowTransition.zoomFade:
      case FlowTransition.shrink:
      case FlowTransition.springIn:
        return fade(1 - .3 * q, scale(.94));
      case FlowTransition.bounce:
      case FlowTransition.elastic:
        return scale(.95);
      case FlowTransition.rotate:
      case FlowTransition.rotateFade:
      case FlowTransition.spin:
      case FlowTransition.swing:
      case FlowTransition.perspective:
      case FlowTransition.tilt:
      case FlowTransition.door:
      case FlowTransition.fold:
        return fade(1 - .4 * q, scale(.92));
      case FlowTransition.bottomSheet:
      case FlowTransition.stackedCards:
        return move(0, -.03, scale(.92));
      case FlowTransition.drop:
      case FlowTransition.unfold:
        return scale(.96);
      case FlowTransition.circularReveal:
      case FlowTransition.horizontalWipe:
      case FlowTransition.verticalWipe:
      case FlowTransition.iris:
      case FlowTransition.radialWipe:
      case FlowTransition.ripple:
      case FlowTransition.diamondReveal:
      case FlowTransition.cornerReveal:
      case FlowTransition.blinds:
      case FlowTransition.splitHorizontal:
      case FlowTransition.splitVertical:
        return scale(.97);
      case FlowTransition.blurFade:
        return fade(1 - .5 * q, blur(8));
      case FlowTransition.blurZoom:
        return fade(1 - .5 * q, scale(.95, blur(8)));
      case FlowTransition.fadeScaleThrough:
        return fade(1 - q / .3, scale(.92));
      case FlowTransition.fadeSlideThrough:
        return fade(1 - q / .3, move(0, -.05));
    }
  }
}

Widget _perspective(Widget child, double x, double y, Alignment alignment) =>
    Transform(
        alignment: alignment,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .001)
          ..rotateX(x)
          ..rotateY(y),
        child: child);

class _DirectionalCurve extends Curve {
  const _DirectionalCurve(this.animation, this.config);
  final Animation<double> animation;
  final FlowConfig config;
  @override
  double transformInternal(double t) =>
      (animation.status == AnimationStatus.reverse
              ? config.reverseCurve ?? config.curve
              : config.curve)
          .transform(t);
}
