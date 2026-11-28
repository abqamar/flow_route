# 1.0.0-dev.2

- Renamed the package from `motion_route` to `flow_route` (import `package:flow_route/flow_route.dart`).
- Added 15 presets: `slideScale`, `slideBlur`, `diamondReveal`, `cornerReveal`, `blinds`, `splitHorizontal`, `splitVertical`, `carousel`, `stackedCards`, `tilt`, `springIn`, `drop`, `unfold`, `fadeScaleThrough`, `fadeSlideThrough` (63 presets total).
- Paired outgoing animations now exist for nearly every preset.
- `bounce` and `elastic` now honour `FlowConfig.curve`.
- New `FlowEffect` operators: `skew`, `flip`, `translate`, `reveal`, `spring`, `dim`, `interval`; new public `FlowSpring` curve and `FlowReveal` enum.
- Added `FlowNav.dialog`, `FlowNav.bottomSheet`, `FlowStagger` and `FlowSwitcher`.
- `FlowNav.resolve` accepts optional `effect` and `reverseDuration`.

# 1.0.0-dev.1

- Expanded the original 20 values to 48 animated presets plus none.
- Added immutable effect composition, custom builders, paired screen animation, configurable curves and durations, RTL and reduced-motion handling.
- Added typed named route declarations, navigation replacement/removal helpers and declarative page support.
- Added interactive gallery source, regression tests, CI workflow and release checklist.
- Release candidate: runtime validation pending.

# 0.1.0

- Initial prototype with core route helpers and 20 transition values.
