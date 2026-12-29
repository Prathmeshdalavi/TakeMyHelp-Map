import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

import 'support.dart';

void main() {
  late FakeSource source;
  late DateTime now;
  late TrackingController controller;
  late int notified;

  setUp(() {
    source = FakeSource();
    now = start;
    controller = TrackingController(source, clock: () => now);
    notified = 0;
    controller.addListener(() => notified++);
  });

  /// Timers are created by `start`, so it runs inside the test's fake time.
  void trackerTest(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (tester) async {
      controller.start();
      await body(tester);
      controller.dispose();
    });
  }

  trackerTest('movement does not rebuild the cards', (tester) async {
    final route = routeFrom(away);
    const helper = HelperSummary(firstName: 'Sample');
    TrackingSnapshot data(LatLng position) => TrackingSnapshot(
      assignmentId: 'a',
      stage: TrackingStage.onTheWay,
      home: home,
      helper: helper,
      fix: fixAt(start, position),
      route: route,
    );
    final first = data(away);
    source.send(first);
    final before = notified;
    source.send(first);
    expect(notified, before);
    source.send(data(nearer));
    expect(controller.helperFix.value!.position, nearer);
  });

  trackerTest('time alone turns live into stale', (tester) async {
    source.send(snapshot(fix: fixAt(start)));
    now = start.add(const Duration(seconds: 61));
    await tester.pump(const Duration(seconds: 1));
    expect(controller.state.phase, TrackingPhase.stale);
  });

  trackerTest('an older or invalid position is ignored', (tester) async {
    final latest = start.add(const Duration(seconds: 10));
    source.send(snapshot(fix: fixAt(latest), route: routeFrom(away)));
    source.send(
      snapshot(fix: fixAt(start, nearer), route: routeFrom(nearer, meters: 10)),
    );
    expect(controller.helperFix.value!.position, away);
    expect(controller.state.remainingMeters, 1400);
    source.send(
      snapshot(fix: fixAt(latest, const LatLng(0, 0)), route: routeFrom(away)),
    );
    expect(controller.helperFix.value!.position, away);
  });

  trackerTest('another helper inherits nothing', (tester) async {
    source.send(snapshot(fix: fixAt(start), route: routeFrom(away)));
    source.send(snapshot(assignment: 'b', stage: TrackingStage.assigned));
    expect(controller.helperFix.value, isNull);
    expect(controller.state.phase, TrackingPhase.waitingForLocation);
    expect(controller.state.eta, isNull);
  });

  trackerTest('an invalid route or home is not shown', (tester) async {
    source.send(snapshot(at: const LatLng(0, 0)));
    expect(controller.state.phase, TrackingPhase.loading);
    source.send(
      snapshot(fix: fixAt(start), route: routeFrom(away, meters: -1)),
    );
    expect(controller.state.showRoute, isFalse);
    expect(controller.state.eta, isNull);
  });

  trackerTest('connection loss keeps what was known', (tester) async {
    source.send(snapshot(fix: fixAt(start), route: routeFrom(away)));
    source.send(null, TrackingConnection.offline);
    expect(controller.state.phase, TrackingPhase.networkLost);
    expect(controller.state.eta, isNotNull);
  });

  trackerTest('a finished visit is no longer watched', (tester) async {
    source.send(snapshot(stage: TrackingStage.completed));
    await tester.pump();
    expect(source.listening, isFalse);
    await controller.retry();
    expect(source.watches, 1);
  });

  trackerTest('a stream that closes early is a failure', (tester) async {
    source.send(snapshot(fix: fixAt(start)));
    source.close();
    await tester.pump();
    expect(controller.state.phase, TrackingPhase.failed);
  });

  trackerTest('retry watches again and keeps the data', (tester) async {
    source.send(snapshot(fix: fixAt(start)));
    source.fail();
    expect(controller.state.phase, TrackingPhase.failed);
    await controller.retry();
    expect(source.watches, 2);
    expect(controller.state.phase, TrackingPhase.live);
  });

  trackerTest('a retry that fails stays failed', (tester) async {
    source.fail();
    source.retryFails = true;
    await controller.retry();
    expect(controller.state.phase, TrackingPhase.failed);
    expect(source.watches, 1);
  });

  trackerTest('of two quick retries only one watches', (tester) async {
    final first = controller.retry();
    final second = controller.retry();
    await Future.wait([first, second]);
    expect(source.watches, 2);
  });
}
