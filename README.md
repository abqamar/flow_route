# Flow Route

A standalone Flutter navigation-transition library: 63 animated presets plus `none`, composable effects, animated dialogs and bottom sheets, staggered and switcher widgets, route-level configuration, named navigation, and declarative pages. No external runtime packages. This is a production-oriented **release candidate**, not a certified release: Flutter analysis, tests and device performance checks have not run in the authoring environment.

## Install locally

```yaml
dependencies:
  flow_route:
    path: ../flow_route
```

```dart
import 'package:flutter/material.dart';
import 'package:flow_route/flow_route.dart';
```

## Direct navigation

```dart
FlowNav.to(context, const ProfileScreen(),
  transition: FlowTransition.zoomFade,
  duration: const Duration(milliseconds: 450),
);
```

`FlowNav.to<T>` returns `Future<T?>`. `FlowNav.back(context, result)` returns a value to its caller; `FlowNav.maybeBack` respects Navigator's maybePop semantics. `replace<T, TO>` and `offAll<T>` support replacement and removal, respectively. The `rootNavigator` option targets the outer Navigator. `FlowNav.native` delegates to Flutter's MaterialPageRoute for platform-default transitions rather than custom effects.

## Named navigation (GetPages style)

```dart
MaterialApp(
  initialRoute: '/',
  onGenerateRoute: FlowNav.routes([
    FlowPage(name: '/', page: () => const HomeScreen(),
      transition: FlowTransition.none),
    FlowPage(name: '/profile', page: () => const ProfileScreen(),
      transition: FlowTransition.sharedAxisX),
    FlowPage<String>.builder(name: '/detail',
      builder: (settings) => DetailScreen(id: settings.arguments as int)),
  ]),
);

final result = await FlowNav.toNamed<String>(context, '/detail', arguments: 42);
```

Declare `FlowPage<T>` with the same result type as `toNamed<T>` when a typed result is required. `replaceNamed` and `offAllNamed` are also available. Duplicate names and empty names throw; unknown names return null or invoke the supplied `fallback` RouteFactory. Named paths are exact strings, not a URL matching engine. The optional `mediaContext` is a context below MediaQuery and outside the Navigator, allowing the factory to resolve reduced motion at creation time. Without it, the visuals are still suppressed at render time but the route can retain its configured duration.

## Navigator and declarative routing

```dart
Navigator.of(context).push(FlowRoute<void>(
  page: const ProfileScreen(), transition: FlowTransition.circularReveal,
));
```

Use `FlowNav.route(context, page)` if you want the duration to honor reduced motion immediately.

With GoRouter (install separately in your app):

```dart
GoRoute(
  path: '/profile',
  pageBuilder: (context, state) => FlowRoutePage<void>(
    key: state.pageKey,
    name: state.name,
    child: const ProfileScreen(),
    transition: FlowTransition.parallax,
  ),
);
```

The same Page class works with Navigator.pages. Route animation config is fixed at route creation; keep a stable page key to update content and use a new key when intentionally replacing the route. GoRouter owns redirects, deep links and browser history; do not mix imperative helpers into a declarative flow without considering its router semantics.

## Global configuration

```dart
FlowNav.configure(const FlowConfig(
  transition: FlowTransition.slideFade,
  duration: Duration(milliseconds: 350),
  reverseDuration: Duration(milliseconds: 250),
  curve: Curves.easeOutCubic,
  reverseCurve: Curves.easeInCubic,
  respectReducedMotion: true,
  respectTextDirection: true,
));
```

Per-route configuration overrides global defaults. A per-route `FlowConfig` is a complete replacement, not a partial merge; use `FlowNav.defaults.copyWith(...)` for partial overrides. An explicit preset overrides an inherited custom entrance chain. Use `FlowNav.reset()` in tests.

## Custom composition

```dart
FlowNav.to(context, const ProfileScreen(),
  effect: const FlowEffect()
    .slide(from: FlowDirection.end, distance: .18)
    .scale(from: .94)
    .fade()
    .blur(from: 5),
);
```

The chain is immutable and wraps effects in order (last appended is outermost). Slide `start` and `end` are logical directions; left/right are physical. Distance is a fraction of the child size. Rotation is in turns; blur is a sigma in logical pixels. Use `custom((context, animation, child) => ...)` to add a widget-based effect. Animation progress is curved, normally 0→1 on entrance. Overshooting curves may exceed that range; custom opacity must clamp it. Avoid expensive work inside animation builders.

## Two-screen effects

```dart
FlowNav.to(context, const ProfileScreen(),
  config: FlowConfig(
    transition: FlowTransition.push,
    outgoing: const FlowEffect().scale(from: .92).fade(from: .65),
  ),
);
```

The previous screen is animated using the incoming route's configuration **when both routes are FlowRoute**. Register the initial screen as a FlowPage (even with `none`) to get paired effects. Standard Flutter routes are not modified by the package. Most presets also animate the previous screen (slides drift, zooms and reveals recede, blur presets defocus). `outgoing` receives reversed progress (1→0 as the new page arrives); custom outgoing overrides the default paired effect. `animatePrevious: false` disables the paired effect. The cube presets are paired perspective/translation approximations, not a physically exact 3D scene. CrossFade, shared-axis and fadeThrough are visual approximations, not Material motion specification implementations. `bottomSheet` is a full-page slide, not a modal bottom sheet. `ripple` is a circular reveal with fade, not a shader.

## Dialogs and bottom sheets

```dart
final ok = await FlowNav.dialog<bool>(context, const ConfirmCard(),
  transition: FlowTransition.springIn);

FlowNav.bottomSheet<void>(context, const FilterSheet());
```

Both are `PopupRoute`s with a dimmed barrier, honouring `duration`, `reverseDuration`, `config`, `effect`, RTL and reduced motion. The effect is applied to the content, so a sheet travels its own height. Defaults are `zoomFade` for dialogs and `bottomSheet` for sheets. Pop with `FlowNav.back(context, result)`. These are visual routes, not Material `showDialog` replacements: wrap content in your own `Dialog`/`Card`; the content is placed in a transparent `Material`.

## In-page animation

```dart
FlowStagger(children: [for (final item in items) ItemCard(item)]);

FlowSwitcher(
  transition: FlowTransition.slideScale,
  child: Text('$count', key: ValueKey(count)),
);
```

`FlowStagger` plays an entrance for each child in sequence (`effect`, `duration`, `itemFraction`, `curve`, `direction`); reduced motion shows everything immediately. `FlowSwitcher` wraps `AnimatedSwitcher` and uses any preset or effect for the swap; children need distinct keys. The outgoing child plays the entrance in reverse.

## Effect operators and springs

Besides `fade`, `slide`, `scale`, `rotate`, `blur` and `custom`, `FlowEffect` offers `skew`, `flip`, `translate` (pixels), `reveal` (circle, diamond, blinds, splits...), `spring`, `dim` (overlay fading out, handy for `outgoing`) and `interval(begin, end, effect)` to sequence effects within one chain. `FlowSpring` is a public `Curve` usable as `FlowConfig.curve`.

```dart
FlowConfig(curve: const FlowSpring(), effect: const FlowEffect()
  .slide(from: FlowDirection.down, distance: .2)
  .interval(.4, 1, const FlowEffect().fade()));
```

## Presets

`none`, `fade`, `left`, `right`, `top`, `bottom`, `slideFade`, `zoomIn`, `zoomOut`, `zoomFade`, `rotate`, `rotateFade`, `flip`, `flipVertical`, `cube`, `blurFade`, `circularReveal`, `diagonal`, `bounce`, `elastic`, `slideFadeRight`, `slideFadeUp`, `slideFadeDown`, `diagonalUp`, `diagonalLeft`, `diagonalDownLeft`, `shrink`, `spin`, `swing`, `door`, `fold`, `perspective`, `horizontalWipe`, `verticalWipe`, `iris`, `radialWipe`, `parallax`, `sharedAxisX`, `sharedAxisY`, `sharedAxisZ`, `fadeThrough`, `bottomSheet`, `cover`, `push`, `crossFade`, `ripple`, `cardFlip`, `cubeVertical`, `blurZoom`, `slideScale`, `slideBlur`, `diamondReveal`, `cornerReveal`, `blinds`, `splitHorizontal`, `splitVertical`, `carousel`, `stackedCards`, `tilt`, `springIn`, `drop`, `unfold`, `fadeScaleThrough`, `fadeSlideThrough`.

Horizontal preset motion mirrors under RTL by default. `respectTextDirection: false` keeps physical direction. `revealOrigin` controls circular, elliptical and radial reveal origins. `FlowTransition.none` uses zero duration. Reduced-motion mode removes the animated rendering; context-aware creation also uses zero duration. The reverse path reverses the entrance with an independent duration/curve (not an arbitrary distinct exit preset). Avoid changing curves mid-transition if continuity is essential.

## Example and validation

The gallery contains all presets, duration controls, RTL and reduced-motion toggles, paired-screen toggle, named routing and a composed effect. Generate the platform shell on your machine; source code and pubspec are included.

```bash
flutter pub get
flutter analyze
flutter test --coverage
cd example
flutter create --platforms=android,ios,web,macos,windows,linux --project-name flow_route_example .
flutter pub get
flutter run -d chrome
```

Use only platforms supported by your installed Flutter SDK and host. A GitHub Actions workflow checks analysis, tests and a web build. The tests cover every preset in LTR and RTL at intermediate and settled frames, configuration, arguments, results, composition, reduced motion and declarative content. They are supplied but unexecuted in the authoring environment.

## Scope and release checklist

- Custom transitions do not implement interactive iOS edge-swipe or Android predictive-back progress. Use `FlowNav.native` where native back behavior matters; test target platform behavior.
- Flutter Hero can be used independently when a compatible HeroController is present. Dedicated shared-element orchestration and shader assets are not included.
- Blur, clipping and perspective can be GPU-intensive. Profile in release/profile mode on low-end devices. No measured frame-rate guarantees are made.
- Confirm analyzer/test results on the minimum supported Flutter SDK and current stable; validate routes, rapid pushes/pops, deep links, state restoration if required, accessibility and web rendering on real devices.
- Run `dart format lib test example/lib`, `flutter analyze`, `flutter test`, and the example. Resolve all findings before releasing.
- Confirm package name availability and owner/repository URL; review MIT license attribution. Remove `publish_to: none`, choose a release version, add actual repository metadata and run `dart pub publish --dry-run` before publishing.
