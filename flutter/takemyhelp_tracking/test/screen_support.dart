import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

import 'support.dart';

/// Stands in for the native map: records what it was asked to draw and do.
class FakeMap implements TrackingMapDriver {
  TrackingMapData data = const TrackingMapData();
  final List<String> moves = [];

  /// False leaves the map loading for ever.
  bool ready = true;
  int builds = 0;

  /// Reports the map ready, for a test that held it back with [ready].
  VoidCallback? finish;

  /// What `sees` answers, in turn; then true.
  final List<bool> seen = [];

  Widget build(
    BuildContext context,
    TrackingMapData next,
    ValueChanged<TrackingMapDriver> onReady,
  ) {
    data = next;
    finish = () => onReady(this);
    return _Ready(
      onBuilt: () {
        builds++;
        if (ready) onReady(this);
      },
    );
  }

  @override
  Future<void> fit(List<LatLng> points, double margin) async =>
      moves.add('fit');

  @override
  Future<void> center(LatLng point, {double? zoom}) async =>
      moves.add('center');

  @override
  Future<bool> sees(LatLng point) async => seen.isEmpty || seen.removeAt(0);

  @override
  Future<void> zoomIn() async => moves.add('zoomIn');

  @override
  Future<void> zoomOut() async => moves.add('zoomOut');
}

class _Ready extends StatefulWidget {
  const _Ready({required this.onBuilt});

  final VoidCallback onBuilt;

  @override
  State<_Ready> createState() => _ReadyState();
}

class _ReadyState extends State<_Ready> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onBuilt();
    });
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(
    key: Key('fake-map'),
    color: Color(0xFFDDDDDD),
    child: SizedBox.expand(),
  );
}

/// A screen on a fake source, fake map and the test's clock.
class Screen {
  Screen(this.tester);

  final WidgetTester tester;
  final source = FakeSource();
  final map = FakeMap();
  int backs = 0;
  int helps = 0;
  int calls = 0;
  int views = 0;
  int settings = 0;
  int switches = 0;

  Future<void> open({
    Size size = const Size(390, 844),
    double textScale = 1,
    Future<LatLng> Function()? locate,
    bool canCall = true,
    bool reduceMotion = false,
    EdgeInsets insets = EdgeInsets.zero,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            padding: insets,
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: TrackingScreen(
            source: source,
            mapBuilder: map.build,
            clock: () => tester.binding.clock.now(),
            onBack: () => backs++,
            onHelp: () => helps++,
            onCallHelper: canCall ? () => calls++ : null,
            onViewBooking: () => views++,
            locate: locate,
            onOpenSettings: () => settings++,
            onOpenLocationSettings: () => switches++,
          ),
        ),
      ),
    );
  }

  DateTime get now => tester.binding.clock.now();

  Future<void> send(
    TrackingSnapshot? data, [
    TrackingConnection connection = TrackingConnection.live,
  ]) async {
    source.send(data, connection);
    await tester.pump();
    await tester.pump();
  }

  Future<void> moving({
    Duration age = Duration.zero,
    TrackingStage stage = TrackingStage.onTheWay,
  }) => send(
    snapshot(
      stage: stage,
      fix: fixAt(now.subtract(age)),
      route: routeFrom(away),
    ),
  );

  /// Removes the screen, so that its timers stop inside the test.
  Future<void> close() => tester.pumpWidget(const SizedBox());
}

void screenTest(String name, Future<void> Function(Screen screen) body) {
  testWidgets(name, (tester) async {
    final screen = Screen(tester);
    await body(screen);
    await screen.close();
  });
}
