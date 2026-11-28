import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flow_route/flow_route.dart';

void main() {
  tearDown(FlowNav.reset);
  for (final effect in FlowTransition.values) {
    for (final direction in TextDirection.values) {
      testWidgets('push/pop ${effect.name} $direction', (tester) async {
        await tester.pumpWidget(MaterialApp(
          builder: (context, child) =>
              Directionality(textDirection: direction, child: child!),
          onGenerateRoute: FlowNav.routes([
            FlowPage(
                name: '/',
                transition: FlowTransition.none,
                page: () => Builder(
                    builder: (context) => Scaffold(
                        body: TextButton(
                            onPressed: () => FlowNav.to(context,
                                const Scaffold(body: Text('destination')),
                                transition: effect),
                            child: const Text('open'))))),
          ]),
        ));
        await tester.tap(find.text('open'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle();
        expect(find.text('destination'), findsOneWidget);
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle();
        expect(find.text('open'), findsOneWidget);
      });
    }
  }
  test('duplicate names rejected and unknown route delegated', () {
    final p = FlowPage(name: '/a', page: () => const SizedBox());
    expect(() => FlowNav.routes([p, p]), throwsArgumentError);
    expect(FlowNav.routes([p])(const RouteSettings(name: '/unknown')), isNull);
  });
  test('configuration and durations', () {
    FlowNav.configure(const FlowConfig(duration: Duration(seconds: 1)));
    expect(FlowRoute<void>(page: const SizedBox()).transitionDuration,
        const Duration(seconds: 1));
    expect(
        FlowRoute<void>(page: const SizedBox(), transition: FlowTransition.none)
            .transitionDuration,
        Duration.zero);
    expect(
        FlowRoute<void>(page: const SizedBox(), reducedMotion: true)
            .reverseTransitionDuration,
        Duration.zero);
    expect(
        () => FlowNav.configure(
            const FlowConfig(duration: Duration(milliseconds: -1))),
        throwsArgumentError);
    expect(() => const FlowEffect().fade(from: 2), throwsRangeError);
  });
  testWidgets('named route arguments and return value', (tester) async {
    final result = ValueNotifier<String?>(null);
    addTearDown(result.dispose);
    await tester.pumpWidget(MaterialApp(
        onGenerateRoute: FlowNav.routes([
      FlowPage(
          name: '/',
          page: () => Builder(
              builder: (context) => Scaffold(
                  body: TextButton(
                      onPressed: () async {
                        result.value = await FlowNav.toNamed<String>(
                            context, '/detail',
                            arguments: 'abc');
                      },
                      child: const Text('open'))))),
      FlowPage<String>.builder(
          name: '/detail',
          builder: (settings) => Builder(
              builder: (context) => Scaffold(
                  body: TextButton(
                      onPressed: () => FlowNav.back(context, 'done'),
                      child: Text(settings.arguments! as String))))),
    ])));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('abc'));
    await tester.pumpAndSettle();
    expect(result.value, 'done');
  });
  testWidgets('custom composition and overshooting curves', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () => FlowNav.to(
                          context,
                          const Scaffold(body: Text('custom')),
                          config: FlowConfig(
                              curve: Curves.elasticOut,
                              effect: const FlowEffect()
                                  .fade()
                                  .slide(distance: .2)
                                  .scale()
                                  .rotate()
                                  .blur()),
                        ),
                    child: const Text('open'))))));
    await tester.tap(find.text('open'));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 35));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
    expect(find.text('custom'), findsOneWidget);
  });
  testWidgets('reduced motion route uses zero duration', (tester) async {
    late FlowRoute<void> route;
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!),
        home: Builder(builder: (context) {
          route = FlowNav.route<void>(context, const SizedBox());
          return const SizedBox();
        })));
    expect(route.transitionDuration, Duration.zero);
  });
  testWidgets('declarative page with stable key updates content',
      (tester) async {
    final text = ValueNotifier('before');
    addTearDown(text.dispose);
    await tester.pumpWidget(MaterialApp(
        home: ValueListenableBuilder<String>(
            valueListenable: text,
            builder: (context, value, _) => Navigator(
                  pages: [
                    FlowRoutePage<void>(
                        key: const ValueKey('page'),
                        child: Scaffold(body: Text(value)))
                  ],
                  onDidRemovePage: (_) {},
                ))));
    await tester.pumpAndSettle();
    expect(find.text('before'), findsOneWidget);
    text.value = 'after';
    await tester.pumpAndSettle();
    expect(find.text('after'), findsOneWidget);
  });

  test('spring curve is exact at endpoints and overshoots', () {
    const spring = FlowSpring();
    expect(spring.transform(0), 0);
    expect(spring.transform(1), 1);
    expect(spring.transform(.3), greaterThan(1));
  });
  testWidgets('bounce honours the configured curve', (tester) async {
    Future<double> scaleAt(Curve curve) async {
      await tester.pumpWidget(MaterialApp(
          key: UniqueKey(),
          home: Builder(
              builder: (context) => TextButton(
                  onPressed: () => FlowNav.to(context, const Text('dest'),
                      config: FlowConfig(
                          transition: FlowTransition.bounce,
                          curve: curve,
                          duration: const Duration(seconds: 1))),
                  child: const Text('open')))));
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      final scale = find
          .ancestor(of: find.text('dest'), matching: find.byType(Transform))
          .evaluate()
          .map((e) => (e.widget as Transform).transform.storage[0])
          .reduce((a, b) => a < b ? a : b);
      await tester.pumpAndSettle();
      return scale;
    }

    final fast = await scaleAt(Curves.easeOutCubic);
    final slow = await scaleAt(Curves.easeIn);
    expect(fast, isNot(closeTo(slow, .001)));
  });
  testWidgets('new effect operators build and settle', (tester) async {
    final effect = const FlowEffect()
        .skew()
        .flip()
        .translate(dy: 20)
        .reveal(kind: FlowReveal.diamond)
        .spring()
        .dim()
        .interval(.2, .8, const FlowEffect().fade());
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => TextButton(
                onPressed: () =>
                    FlowNav.to(context, const Text('dest'), effect: effect),
                child: const Text('open')))));
    await tester.tap(find.text('open'));
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
    expect(find.text('dest'), findsOneWidget);
    expect(() => const FlowEffect().interval(.8, .2, const FlowEffect()),
        throwsArgumentError);
    expect(() => const FlowEffect().spring(from: 0), throwsArgumentError);
  });
  for (final sheet in [false, true]) {
    testWidgets(
        '${sheet ? 'bottomSheet' : 'dialog'} returns a result and dismisses',
        (tester) async {
      String? result;
      await tester.pumpWidget(MaterialApp(
          home: Builder(
              builder: (context) => TextButton(
                  onPressed: () async {
                    final content = Builder(
                        builder: (context) => TextButton(
                            onPressed: () => FlowNav.back(context, 'ok'),
                            child: const Text('content')));
                    result = await (sheet
                        ? FlowNav.bottomSheet<String>(context, content)
                        : FlowNav.dialog<String>(context, content));
                  },
                  child: const Text('open')))));
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      await tester.tap(find.text('content'));
      await tester.pumpAndSettle();
      expect(result, 'ok');
      expect(find.text('content'), findsNothing);
    });
  }
  testWidgets('dialog barrier tap dismisses', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => TextButton(
                onPressed: () => FlowNav.dialog<void>(
                    context,
                    const SizedBox(
                        width: 50, height: 50, child: Text('content'))),
                child: const Text('open')))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('content'), findsNothing);
  });
  testWidgets('stagger reveals every child; reduced motion is immediate',
      (tester) async {
    Widget app({bool reduced = false}) => MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!),
        home: const Scaffold(
            body: FlowStagger(children: [Text('a'), Text('b'), Text('c')])));
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.text('c'), findsOneWidget);
    await tester.pumpWidget(Container());
    await tester.pumpWidget(app(reduced: true));
    expect(find.text('a'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: FlowStagger(children: [Text('solo')]))));
    await tester.pumpAndSettle();
    expect(find.text('solo'), findsOneWidget);
  });
  testWidgets('switcher swaps children', (tester) async {
    Widget app(String key) => MaterialApp(
        home: FlowSwitcher(
            transition: FlowTransition.slideScale,
            child: Text(key, key: ValueKey(key))));
    await tester.pumpWidget(app('one'));
    await tester.pumpWidget(app('two'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.text('one'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('one'), findsNothing);
    expect(find.text('two'), findsOneWidget);
  });
}
