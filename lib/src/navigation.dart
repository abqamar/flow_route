import 'package:flutter/material.dart';
import 'config.dart';
import 'engine.dart';

/// Native Flutter route; pairs with other FlowRoutes for outgoing effects.
class FlowRoute<T> extends PageRouteBuilder<T> {
  FlowRoute(
      {required Widget page,
      FlowTransition? transition,
      FlowConfig? config,
      FlowEffect? effect,
      Duration? duration,
      Duration? reverseDuration,
      RouteSettings? settings,
      bool maintainState = true,
      bool fullscreenDialog = false,
      bool opaque = true,
      bool reducedMotion = false})
      : this._(
            page: page,
            config: FlowNav._resolve(config, transition, duration,
                effect: effect, reverseDuration: reverseDuration),
            settings: settings,
            maintainState: maintainState,
            fullscreenDialog: fullscreenDialog,
            opaque: opaque,
            reducedMotion: reducedMotion);

  FlowRoute._(
      {required Widget page,
      required this.config,
      RouteSettings? settings,
      required bool maintainState,
      required bool fullscreenDialog,
      required bool opaque,
      required bool reducedMotion})
      : super(
            settings: settings,
            maintainState: maintainState,
            fullscreenDialog: fullscreenDialog,
            opaque: opaque,
            allowSnapshotting: false,
            transitionDuration: config.isInstant || reducedMotion
                ? Duration.zero
                : config.duration,
            reverseTransitionDuration: config.isInstant || reducedMotion
                ? Duration.zero
                : config.reverseDuration,
            pageBuilder: (context, animation, secondaryAnimation) => page) {
    config.validate();
  }

  final FlowConfig config;
  FlowConfig? _nextConfig;

  @override
  void didChangeNext(Route<dynamic>? nextRoute) {
    // Retain the departing route's config while its reverse animation runs.
    if (nextRoute is FlowRoute<dynamic>) {
      _nextConfig = nextRoute.config;
    } else if (nextRoute != null) {
      _nextConfig = null;
    }
    super.didChangeNext(nextRoute);
  }

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation) {
    final current = settings;
    if (current is FlowRoutePage<T>) return current.child;
    return super.buildPage(context, animation, secondaryAnimation);
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    final incoming =
        FlowEngine.build(context, animation, secondaryAnimation, child, config);
    final next = _nextConfig;
    return ClipRect(
        child: next == null
            ? incoming
            : FlowEngine.previous(context, secondaryAnimation, incoming, next));
  }
}

/// Declarative Navigator.pages and GoRouter pageBuilder integration.
/// Keep the page key stable to preserve state; use a new key for a new route.
class FlowRoutePage<T> extends Page<T> {
  const FlowRoutePage(
      {required this.child,
      this.transition,
      this.config,
      this.effect,
      this.duration,
      this.reverseDuration,
      this.maintainState = true,
      this.fullscreenDialog = false,
      this.opaque = true,
      super.key,
      super.name,
      super.arguments,
      super.restorationId});
  final Widget child;
  final FlowTransition? transition;
  final FlowConfig? config;
  final FlowEffect? effect;
  final Duration? duration, reverseDuration;
  final bool maintainState, fullscreenDialog, opaque;
  @override
  Route<T> createRoute(BuildContext context) {
    final resolved = FlowNav._resolve(config, transition, duration,
        effect: effect, reverseDuration: reverseDuration);
    return FlowRoute<T>(
        page: child,
        config: resolved,
        settings: this,
        maintainState: maintainState,
        fullscreenDialog: fullscreenDialog,
        opaque: opaque,
        reducedMotion: FlowEngine.reduced(context, resolved));
  }
}

/// Named route declaration. Use [FlowPage.builder] for typed argument parsing.
class FlowPage<T> {
  const FlowPage(
      {required this.name,
      required Widget Function() page,
      this.transition,
      this.duration,
      this.reverseDuration,
      this.config,
      this.effect,
      this.maintainState = true,
      this.fullscreenDialog = false})
      : page = page,
        builder = null;
  const FlowPage.builder(
      {required this.name,
      required Widget Function(RouteSettings) builder,
      this.transition,
      this.duration,
      this.reverseDuration,
      this.config,
      this.effect,
      this.maintainState = true,
      this.fullscreenDialog = false})
      : builder = builder,
        page = null;
  final String name;
  final Widget Function()? page;
  final Widget Function(RouteSettings)? builder;
  final FlowTransition? transition;
  final Duration? duration, reverseDuration;
  final FlowConfig? config;
  final FlowEffect? effect;
  final bool maintainState, fullscreenDialog;

  Widget build(RouteSettings settings) => builder?.call(settings) ?? page!();

  Route<T> _create(RouteSettings settings, FlowConfig resolved, bool reduced) =>
      FlowRoute<T>(
          page: build(settings),
          config: resolved,
          settings: settings,
          maintainState: maintainState,
          fullscreenDialog: fullscreenDialog,
          reducedMotion: reduced);
}

/// Context-based helpers. No global Navigator key or state-management dependency.
abstract final class FlowNav {
  static FlowConfig _defaults = const FlowConfig();
  static FlowConfig get defaults => _defaults;
  static void configure(FlowConfig config) {
    config.validate();
    _defaults = config;
  }

  static void reset() => _defaults = const FlowConfig();

  static FlowConfig resolve(FlowConfig? config, FlowTransition? transition,
          [Duration? duration,
          FlowEffect? effect,
          Duration? reverseDuration]) =>
      _resolve(config, transition, duration,
          effect: effect, reverseDuration: reverseDuration);

  static FlowConfig _resolve(
      FlowConfig? config, FlowTransition? transition, Duration? duration,
      {FlowEffect? effect, Duration? reverseDuration}) {
    final resolved = (config ?? _defaults).copyWith(
        transition: transition,
        duration: duration,
        reverseDuration: reverseDuration,
        effect: effect,
        clearEffect: transition != null && effect == null);
    resolved.validate();
    return resolved;
  }

  static FlowRoute<T> route<T>(BuildContext context, Widget page,
      {FlowTransition? transition,
      FlowConfig? config,
      FlowEffect? effect,
      Duration? duration,
      Duration? reverseDuration,
      RouteSettings? settings,
      bool fullscreenDialog = false,
      bool maintainState = true}) {
    final resolved = _resolve(config, transition, duration,
        effect: effect, reverseDuration: reverseDuration);
    return FlowRoute<T>(
        page: page,
        config: resolved,
        settings: settings,
        fullscreenDialog: fullscreenDialog,
        maintainState: maintainState,
        reducedMotion: FlowEngine.reduced(context, resolved));
  }

  static Future<T?> to<T>(BuildContext context, Widget page,
          {FlowTransition? transition,
          FlowConfig? config,
          FlowEffect? effect,
          Duration? duration,
          Duration? reverseDuration,
          RouteSettings? settings,
          bool rootNavigator = false,
          bool fullscreenDialog = false}) =>
      Navigator.of(context, rootNavigator: rootNavigator).push<T>(route<T>(
          context, page,
          transition: transition,
          config: config,
          effect: effect,
          duration: duration,
          reverseDuration: reverseDuration,
          settings: settings,
          fullscreenDialog: fullscreenDialog));

  static Future<T?> replace<T, TO>(BuildContext context, Widget page,
          {FlowTransition? transition,
          FlowConfig? config,
          FlowEffect? effect,
          TO? result,
          bool rootNavigator = false}) =>
      Navigator.of(context, rootNavigator: rootNavigator)
          .pushReplacement<T, TO>(
              route<T>(context, page,
                  transition: transition, config: config, effect: effect),
              result: result);

  static Future<T?> offAll<T>(BuildContext context, Widget page,
          {FlowTransition? transition,
          FlowConfig? config,
          FlowEffect? effect,
          bool rootNavigator = false,
          RoutePredicate? until}) =>
      Navigator.of(context, rootNavigator: rootNavigator).pushAndRemoveUntil<T>(
          route<T>(context, page,
              transition: transition, config: config, effect: effect),
          until ?? (_) => false);

  /// Uses Flutter's platform transition rather than a custom Flow effect.
  static Future<T?> native<T>(BuildContext context, Widget page,
          {bool rootNavigator = false, RouteSettings? settings}) =>
      Navigator.of(context, rootNavigator: rootNavigator).push<T>(
          MaterialPageRoute<T>(builder: (_) => page, settings: settings));

  static Future<T?> toNamed<T>(BuildContext context, String name,
          {Object? arguments, bool rootNavigator = false}) =>
      Navigator.of(context, rootNavigator: rootNavigator)
          .pushNamed<T>(name, arguments: arguments);

  static Future<T?> replaceNamed<T, TO>(BuildContext context, String name,
          {Object? arguments, TO? result, bool rootNavigator = false}) =>
      Navigator.of(context, rootNavigator: rootNavigator)
          .pushReplacementNamed<T, TO>(name,
              arguments: arguments, result: result);

  static Future<T?> offAllNamed<T>(BuildContext context, String name,
          {Object? arguments,
          RoutePredicate? until,
          bool rootNavigator = false}) =>
      Navigator.of(context, rootNavigator: rootNavigator)
          .pushNamedAndRemoveUntil<T>(name, until ?? (_) => false,
              arguments: arguments);

  /// Animated dialog. [child] is centered; defaults to [FlowTransition.zoomFade].
  static Future<T?> dialog<T>(BuildContext context, Widget child,
          {FlowTransition? transition,
          FlowConfig? config,
          FlowEffect? effect,
          Duration? duration,
          Duration? reverseDuration,
          bool barrierDismissible = true,
          Color? barrierColor = const Color(0x8a000000),
          String? barrierLabel,
          bool rootNavigator = true,
          RouteSettings? settings}) =>
      _overlay<T>(
          context,
          child,
          FlowTransition.zoomFade,
          Alignment.center,
          false,
          transition,
          config,
          effect,
          duration,
          reverseDuration,
          barrierDismissible,
          barrierColor,
          barrierLabel,
          rootNavigator,
          settings);

  /// Animated bottom sheet, full width and bottom aligned; defaults to
  /// [FlowTransition.bottomSheet]. Pops with the Navigator like any route.
  static Future<T?> bottomSheet<T>(BuildContext context, Widget child,
          {FlowTransition? transition,
          FlowConfig? config,
          FlowEffect? effect,
          Duration? duration,
          Duration? reverseDuration,
          bool isDismissible = true,
          Color? barrierColor = const Color(0x8a000000),
          String? barrierLabel,
          bool rootNavigator = true,
          RouteSettings? settings}) =>
      _overlay<T>(
          context,
          child,
          FlowTransition.bottomSheet,
          Alignment.bottomCenter,
          true,
          transition,
          config,
          effect,
          duration,
          reverseDuration,
          isDismissible,
          barrierColor,
          barrierLabel,
          rootNavigator,
          settings);

  static Future<T?> _overlay<T>(
      BuildContext context,
      Widget child,
      FlowTransition fallback,
      Alignment alignment,
      bool fullWidth,
      FlowTransition? transition,
      FlowConfig? config,
      FlowEffect? effect,
      Duration? duration,
      Duration? reverseDuration,
      bool dismissible,
      Color? barrierColor,
      String? barrierLabel,
      bool rootNavigator,
      RouteSettings? settings) {
    final resolved = _resolve(
        config,
        transition ?? (config == null && effect == null ? fallback : null),
        duration,
        effect: effect,
        reverseDuration: reverseDuration);
    return Navigator.of(context, rootNavigator: rootNavigator).push<T>(
        _FlowOverlayRoute<T>(
            child: child,
            config: resolved,
            alignment: alignment,
            fullWidth: fullWidth,
            reduced: FlowEngine.reduced(context, resolved),
            dismissible: dismissible,
            color: barrierColor,
            settings: settings,
            label: dismissible
                ? barrierLabel ??
                    Localizations.of<MaterialLocalizations>(
                            context, MaterialLocalizations)
                        ?.modalBarrierDismissLabel ??
                    'Dismiss'
                : null));
  }

  static void back<T>(BuildContext context, [T? result]) =>
      Navigator.of(context).pop<T>(result);
  static Future<bool> maybeBack<T>(BuildContext context, [T? result]) =>
      Navigator.of(context).maybePop<T>(result);

  static RouteFactory routes(List<FlowPage> pages,
      {RouteFactory? fallback, BuildContext? mediaContext}) {
    final map = <String, FlowPage>{};
    for (final page in pages) {
      if (page.name.isEmpty || map.containsKey(page.name)) {
        throw ArgumentError('Invalid or duplicate route: ${page.name}');
      }
      map[page.name] = page;
    }
    return (settings) {
      final p = map[settings.name];
      if (p == null) return fallback?.call(settings);
      final config = _resolve(p.config, p.transition, p.duration,
          effect: p.effect, reverseDuration: p.reverseDuration);
      return p._create(settings, config,
          mediaContext != null && FlowEngine.reduced(mediaContext, config));
    };
  }
}

class _FlowOverlayRoute<T> extends PopupRoute<T> {
  _FlowOverlayRoute(
      {required this.child,
      required this.config,
      required this.alignment,
      required this.fullWidth,
      required this.reduced,
      required this.dismissible,
      required this.color,
      required this.label,
      super.settings}) {
    config.validate();
  }
  final Widget child;
  final FlowConfig config;
  final Alignment alignment;
  final bool fullWidth, reduced, dismissible;
  final Color? color;
  final String? label;

  bool get _instant => config.isInstant || reduced;

  @override
  bool get barrierDismissible => dismissible;
  @override
  Color? get barrierColor => color;
  @override
  String? get barrierLabel => label;
  @override
  Duration get transitionDuration => _instant ? Duration.zero : config.duration;
  @override
  Duration get reverseTransitionDuration =>
      _instant ? Duration.zero : config.reverseDuration;

  // The effect is applied to the content only, so a sheet travels its own
  // height rather than the screen's.
  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation) {
    final content = FlowEngine.build(
        context,
        animation,
        secondaryAnimation,
        fullWidth ? SizedBox(width: double.infinity, child: child) : child,
        config);
    return Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        child: Align(
            alignment: alignment,
            child: Material(type: MaterialType.transparency, child: content)));
  }
}
