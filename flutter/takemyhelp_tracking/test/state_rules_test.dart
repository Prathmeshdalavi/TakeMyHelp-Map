import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

import 'support.dart';

void main() {
  group('freshness', () {
    const policy = FreshnessPolicy();
    Freshness after(Duration age) => policy.of(start, start.add(age));

    test('changes at 60 seconds and after 5 minutes', () {
      expect(after(const Duration(seconds: 59)), Freshness.live);
      expect(after(const Duration(seconds: 60)), Freshness.stale);
      expect(after(const Duration(minutes: 5)), Freshness.stale);
      expect(after(const Duration(minutes: 5, seconds: 1)), Freshness.offline);
    });

    test('a time far in the future is not trusted as live', () {
      expect(after(const Duration(seconds: -30)), Freshness.live);
      expect(after(const Duration(minutes: -2)), Freshness.stale);
    });
  });

  group('view state', () {
    TrackingViewState derive(
      TrackingSnapshot? data, {
      TrackingConnection connection = TrackingConnection.live,
      bool failed = false,
      Duration age = Duration.zero,
    }) => TrackingViewState.derive(
      snapshot: data,
      connection: connection,
      failed: failed,
      now: start.add(age),
      freshness: const FreshnessPolicy(),
    );

    final moving = snapshot(fix: fixAt(start), route: routeFrom(away));

    test('live shows an exact arrival time', () {
      final state = derive(moving);
      expect(state.phase, TrackingPhase.live);
      expect(state.marker, HelperMarkerStyle.live);
      expect(state.eta, const Duration(minutes: 8));
      expect(state.etaIsApproximate, isFalse);
      expect(state.remainingMeters, 1400);
      expect(state.minutesSinceUpdate, 0);
    });

    test('stale is approximate and dimmed', () {
      final state = derive(moving, age: const Duration(minutes: 2));
      expect(state.phase, TrackingPhase.stale);
      expect(state.marker, HelperMarkerStyle.stale);
      expect(state.etaIsApproximate, isTrue);
      expect(state.routeDimmed, isTrue);
      expect(state.minutesSinceUpdate, 2);
    });

    test('helper offline hides arrival time, distance and route', () {
      final state = derive(moving, age: const Duration(minutes: 6));
      expect(state.phase, TrackingPhase.helperOffline);
      expect(state.marker, HelperMarkerStyle.faded);
      expect(state.eta, isNull);
      expect(state.remainingMeters, isNull);
      expect(state.showRoute, isFalse);
    });

    test('network loss outranks age, but old data still looks old', () {
      final recent = derive(moving, connection: TrackingConnection.offline);
      expect(recent.phase, TrackingPhase.networkLost);
      expect(recent.etaIsApproximate, isTrue);
      expect(recent.marker, HelperMarkerStyle.stale);

      final old = derive(
        moving,
        connection: TrackingConnection.reconnecting,
        age: const Duration(minutes: 9),
      );
      expect(old.phase, TrackingPhase.networkLost);
      expect(old.reconnecting, isTrue);
      expect(old.eta, isNull);
      expect(old.marker, HelperMarkerStyle.faded);
    });

    test('arrived and ended outrank everything', () {
      final arrived = derive(
        snapshot(stage: TrackingStage.arrived, fix: fixAt(start)),
        connection: TrackingConnection.offline,
        failed: true,
      );
      expect(arrived.phase, TrackingPhase.arrived);
      expect(arrived.eta, isNull);
      for (final stage in [TrackingStage.completed, TrackingStage.cancelled]) {
        final ended = derive(snapshot(stage: stage, fix: fixAt(start)));
        expect(ended.phase, TrackingPhase.ended);
        expect(ended.marker, HelperMarkerStyle.hidden);
      }
    });

    test('a failure after data never looks live', () {
      final state = derive(moving, failed: true);
      expect(state.phase, TrackingPhase.failed);
      expect(state.marker, HelperMarkerStyle.stale);
      expect(state.etaIsApproximate, isTrue);
    });

    test('with no data: loading, network lost or failed', () {
      expect(derive(null).phase, TrackingPhase.loading);
      expect(
        derive(null, connection: TrackingConnection.offline).phase,
        TrackingPhase.networkLost,
      );
      expect(derive(null, failed: true).phase, TrackingPhase.failed);
    });
  });
}
