import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';
import 'package:tracking_example/mock/mock_tracking_source.dart';

/// Every scenario, run through the real controller on the test's fake clock.
void main() {
  void scenarioTest(
    String name,
    MockScenario scenario,
    Future<void> Function(
      WidgetTester tester,
      TrackingController controller,
      List<TrackingPhase> phases,
    )
    body,
  ) {
    testWidgets(name, (tester) async {
      DateTime now() => tester.binding.clock.now();
      final source = MockTrackingSource(scenario, clock: now);
      final controller = TrackingController(source, clock: now);
      final phases = <TrackingPhase>[];
      controller.addListener(() {
        if (phases.isEmpty || phases.last != controller.state.phase) {
          phases.add(controller.state.phase);
        }
      });
      controller.start();
      await body(tester, controller, phases);
      controller.dispose();
      source.dispose();
    });
  }

  Future<void> pass(WidgetTester tester, Duration time) async {
    for (var i = 0; i < time.inSeconds; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  scenarioTest(
    'journey gets closer and ends in arrival',
    MockScenario.journey,
    (tester, controller, phases) async {
      await pass(tester, const Duration(seconds: 3));
      final first = controller.state;
      expect(first.phase, TrackingPhase.live);
      await pass(tester, const Duration(seconds: 15));
      expect(
        controller.state.remainingMeters,
        lessThan(first.remainingMeters!),
      );
      expect(controller.state.eta, lessThan(first.eta!));
      await pass(tester, const Duration(seconds: 60));
      expect(phases, [TrackingPhase.live, TrackingPhase.arrived]);
    },
  );

  scenarioTest(
    'waiting has no position or arrival time',
    MockScenario.waiting,
    (tester, controller, _) async {
      await pass(tester, const Duration(seconds: 6));
      expect(controller.state.phase, TrackingPhase.waitingForLocation);
      expect(controller.state.eta, isNull);
      expect(controller.helperFix.value, isNull);
    },
  );

  scenarioTest(
    'lost signal becomes stale, then offline',
    MockScenario.signalLost,
    (tester, controller, phases) async {
      await pass(tester, const Duration(minutes: 7));
      expect(phases, [
        TrackingPhase.live,
        TrackingPhase.stale,
        TrackingPhase.helperOffline,
      ]);
      expect(controller.state.eta, isNull);
    },
  );

  scenarioTest(
    'stopped sharing keeps the last point, faded',
    MockScenario.stoppedSharing,
    (tester, controller, _) async {
      await pass(tester, const Duration(seconds: 12));
      expect(controller.state.phase, TrackingPhase.helperOffline);
      expect(controller.state.marker, HelperMarkerStyle.faded);
      expect(controller.helperFix.value, isNotNull);
    },
  );

  scenarioTest('network drop is shown and recovers', MockScenario.networkDrop, (
    tester,
    _,
    phases,
  ) async {
    await pass(tester, const Duration(seconds: 30));
    expect(phases, [
      TrackingPhase.live,
      TrackingPhase.networkLost,
      TrackingPhase.live,
    ]);
  });

  scenarioTest('no route means no arrival time', MockScenario.noRoute, (
    tester,
    controller,
    _,
  ) async {
    await pass(tester, const Duration(seconds: 6));
    expect(controller.state.phase, TrackingPhase.live);
    expect(controller.state.showRoute, isFalse);
    expect(controller.state.eta, isNull);
  });

  scenarioTest('cancelled ends tracking', MockScenario.cancelled, (
    tester,
    controller,
    _,
  ) async {
    await pass(tester, const Duration(seconds: 15));
    expect(controller.state.phase, TrackingPhase.ended);
  });

  scenarioTest('failure recovers after retry', MockScenario.failure, (
    tester,
    controller,
    _,
  ) async {
    await pass(tester, const Duration(seconds: 12));
    expect(controller.state.phase, TrackingPhase.failed);
    await controller.retry();
    await pass(tester, const Duration(seconds: 3));
    expect(controller.state.phase, TrackingPhase.live);
  });

  scenarioTest('loading gives up, and retry loads', MockScenario.neverLoads, (
    tester,
    controller,
    _,
  ) async {
    await pass(tester, const Duration(seconds: 14));
    expect(controller.state.phase, TrackingPhase.loading);
    await pass(tester, const Duration(seconds: 2));
    expect(controller.state.phase, TrackingPhase.failed);
    await controller.retry();
    await pass(tester, const Duration(seconds: 1));
    expect(controller.state.phase, TrackingPhase.live);
  });
}
