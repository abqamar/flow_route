import 'package:flutter/material.dart';
import 'package:flow_route/flow_route.dart';

void main() => runApp(const GalleryApp());

class GalleryApp extends StatefulWidget {
  const GalleryApp({super.key});
  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState extends State<GalleryApp> {
  bool rtl = false, reduced = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
        builder: (context, child) => Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                    disableAnimations:
                        reduced || MediaQuery.of(context).disableAnimations),
                child: child!)),
        title: 'Flow Route',
        theme: ThemeData(
            colorSchemeSeed: const Color(0xff3657c9), useMaterial3: true),
        darkTheme: ThemeData(
            colorSchemeSeed: const Color(0xff3657c9),
            brightness: Brightness.dark),
        initialRoute: '/',
        onGenerateRoute: FlowNav.routes([
          FlowPage(
              name: '/',
              page: () => Gallery(
                  onRtl: (v) => setState(() => rtl = v),
                  onReduced: (v) => setState(() => reduced = v)),
              transition: FlowTransition.none),
          FlowPage(
              name: '/named',
              page: () => const Destination(label: 'Named route'),
              transition: FlowTransition.sharedAxisX),
        ]),
      );
}

class Gallery extends StatefulWidget {
  const Gallery({super.key, required this.onRtl, required this.onReduced});
  final ValueChanged<bool> onRtl, onReduced;
  @override
  State<Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<Gallery> {
  double duration = 500;
  bool rtl = false, reduced = false, paired = true;
  String query = '';
  @override
  Widget build(BuildContext context) {
    final items = FlowTransition.values
        .where((e) => e.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Flow Route / Gallery')),
      body: Column(children: [
        Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
                onChanged: (s) => setState(() => query = s),
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    labelText: 'Search transitions',
                    border: OutlineInputBorder()))),
        Text('Duration: ${duration.round()} ms'),
        Slider(
            value: duration,
            min: 100,
            max: 1500,
            divisions: 14,
            onChanged: (v) => setState(() => duration = v)),
        Wrap(spacing: 8, children: [
          FilterChip(
              label: const Text('RTL'),
              selected: rtl,
              onSelected: (v) {
                setState(() => rtl = v);
                widget.onRtl(v);
              }),
          FilterChip(
              label: const Text('Reduced motion'),
              selected: reduced,
              onSelected: (v) {
                setState(() => reduced = v);
                widget.onReduced(v);
              }),
          FilterChip(
              label: const Text('Paired screens'),
              selected: paired,
              onSelected: (v) => setState(() => paired = v)),
        ]),
        Wrap(spacing: 8, children: [
          TextButton(
              onPressed: () => FlowNav.toNamed(context, '/named'),
              child: const Text('Named route')),
          TextButton(
              onPressed: () => FlowNav.dialog<void>(
                  context,
                  Card(
                      child: Padding(
                          padding: const EdgeInsets.all(24),
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            const Text('Animated dialog'),
                            TextButton(
                                onPressed: () => FlowNav.back(context),
                                child: const Text('Close'))
                          ])))),
              child: const Text('Dialog')),
          TextButton(
              onPressed: () => FlowNav.bottomSheet<void>(
                  context,
                  Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                          padding: const EdgeInsets.all(24),
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            const Text('Animated bottom sheet'),
                            TextButton(
                                onPressed: () => FlowNav.back(context),
                                child: const Text('Close'))
                          ])))),
              child: const Text('Bottom sheet')),
          TextButton(
              onPressed: () => FlowNav.to(context, const StaggerDemo(),
                  transition: FlowTransition.springIn),
              child: const Text('Stagger + switcher')),
          TextButton(
              onPressed: () => FlowNav.to(
                  context, const Destination(label: 'Custom effect'),
                  effect: const FlowEffect()
                      .slide(distance: .2)
                      .fade()
                      .scale()
                      .blur(),
                  duration: Duration(milliseconds: duration.round())),
              child: const Text('Custom chain')),
        ]),
        Expanded(
            child: ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final effect = items[i];
                  return ListTile(
                      leading: const Icon(Icons.animation),
                      title: Text(effect.name),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => FlowNav.to(
                            context,
                            Destination(label: effect.name),
                            config: FlowConfig(
                                transition: effect,
                                duration:
                                    Duration(milliseconds: duration.round()),
                                reverseDuration:
                                    Duration(milliseconds: duration.round()),
                                animatePrevious: paired),
                          ));
                })),
      ]),
    );
  }
}

class Destination extends StatelessWidget {
  const Destination({super.key, required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(label)),
        body: Center(
            child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.auto_awesome,
                      size: 88, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 24),
                  Text(label,
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 16),
                  FilledButton(
                      onPressed: () => FlowNav.maybeBack(context),
                      child: const Text('Return to gallery')),
                ]))),
      );
}

class StaggerDemo extends StatefulWidget {
  const StaggerDemo({super.key});
  @override
  State<StaggerDemo> createState() => _StaggerDemoState();
}

class _StaggerDemoState extends State<StaggerDemo> {
  int count = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Stagger + switcher')),
        body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              FlowStagger(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 1; i <= 5; i++)
                      Card(child: ListTile(title: Text('Item $i')))
                  ]),
              const SizedBox(height: 24),
              FlowSwitcher(
                  transition: FlowTransition.slideScale,
                  child: Text('$count',
                      key: ValueKey(count),
                      style: Theme.of(context).textTheme.displayMedium)),
              FilledButton(
                  onPressed: () => setState(() => count++),
                  child: const Text('Increment')),
            ])),
      );
}
