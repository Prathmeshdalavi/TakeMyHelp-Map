import 'package:flutter/foundation.dart';

import '../data/tracking_models.dart';
import 'freshness.dart';

/// The one headline state of the screen.
enum TrackingPhase {
  loading,
  waitingForLocation,
  live,
  stale,
  helperOffline,
  networkLost,
  arrived,
  ended,
  failed,
}

/// How the helper marker is drawn.
enum HelperMarkerStyle { hidden, live, stale, faded }

/// What the screen shows, apart from the helper's position, which moves too often to rebuild cards.
@immutable
class TrackingViewState {
  const TrackingViewState({
    required this.phase,
    this.snapshot,
    this.reconnecting = false,
    this.marker = HelperMarkerStyle.hidden,
    this.showRoute = false,
    this.routeDimmed = false,
    this.eta,
    this.etaIsApproximate = false,
    this.remainingMeters,
    this.minutesSinceUpdate,
  });

  final TrackingPhase phase;

  /// The last snapshot, for names, home, stage and the route line. Read the position from
  /// `TrackingController.helperFix`, and show only what the fields below allow.
  final TrackingSnapshot? snapshot;

  /// With [TrackingPhase.networkLost]: the source is trying again.
  final bool reconnecting;
  final HelperMarkerStyle marker;
  final bool showRoute;
  final bool routeDimmed;

  /// Null when it must not be shown.
  final Duration? eta;
  final bool etaIsApproximate;
  final int? remainingMeters;

  /// Whole minutes since the helper's position was recorded; 0 is "just now".
  final int? minutesSinceUpdate;

  /// Derives the screen from what is known. The first rule that applies wins: ended, arrived, failed,
  /// network, helper offline, stale, live.
  factory TrackingViewState.derive({
    required TrackingSnapshot? snapshot,
    required TrackingConnection connection,
    required bool failed,
    required DateTime now,
    required FreshnessPolicy freshness,
  }) {
    final networkLost =
        connection == TrackingConnection.offline ||
        connection == TrackingConnection.reconnecting;
    final reconnecting = connection == TrackingConnection.reconnecting;

    if (snapshot == null) {
      return TrackingViewState(
        phase: failed
            ? TrackingPhase.failed
            : networkLost
            ? TrackingPhase.networkLost
            : TrackingPhase.loading,
        reconnecting: !failed && reconnecting,
      );
    }

    final stage = snapshot.stage;
    if (stage == TrackingStage.completed || stage == TrackingStage.cancelled) {
      return TrackingViewState(phase: TrackingPhase.ended, snapshot: snapshot);
    }

    final fix = snapshot.fix;
    final minutes = fix == null
        ? null
        : now.difference(fix.recordedAt).inMinutes.clamp(0, 1 << 31);

    if (stage == TrackingStage.arrived) {
      return TrackingViewState(
        phase: TrackingPhase.arrived,
        snapshot: snapshot,
        marker: fix == null ? HelperMarkerStyle.hidden : HelperMarkerStyle.live,
      );
    }

    final age = fix == null ? null : freshness.of(fix.recordedAt, now);
    final gone = !snapshot.helperSharing || age == Freshness.offline;
    final current = !failed && !networkLost && !gone && age == Freshness.live;

    final phase = failed
        ? TrackingPhase.failed
        : networkLost
        ? TrackingPhase.networkLost
        : gone
        ? TrackingPhase.helperOffline
        : switch (age) {
            null => TrackingPhase.waitingForLocation,
            Freshness.stale => TrackingPhase.stale,
            _ => TrackingPhase.live,
          };

    // Old data looks old, whatever the headline says.
    final route = fix == null || gone ? null : snapshot.route;
    return TrackingViewState(
      phase: phase,
      snapshot: snapshot,
      reconnecting: !failed && reconnecting,
      marker: fix == null
          ? HelperMarkerStyle.hidden
          : gone
          ? HelperMarkerStyle.faded
          : current
          ? HelperMarkerStyle.live
          : HelperMarkerStyle.stale,
      showRoute: route != null,
      routeDimmed: route != null && !current,
      eta: route?.remaining,
      etaIsApproximate: route != null && !current,
      remainingMeters: route?.remainingMeters,
      minutesSinceUpdate: minutes,
    );
  }

  // The snapshot is compared by what it puts on screen. Its position is left out: it moves on
  // `TrackingController.helperFix`.
  List<Object?> get _values => [
    phase,
    snapshot?.assignmentId,
    snapshot?.stage,
    snapshot?.home,
    snapshot?.addressLabel,
    snapshot?.helper,
    snapshot?.route,
    reconnecting,
    marker,
    showRoute,
    routeDimmed,
    eta,
    etaIsApproximate,
    remainingMeters,
    minutesSinceUpdate,
  ];

  @override
  bool operator ==(Object other) =>
      other is TrackingViewState && listEquals(other._values, _values);

  @override
  int get hashCode => Object.hashAll(_values);

  @override
  String toString() => 'TrackingViewState(${phase.name}, ${marker.name})';
}
