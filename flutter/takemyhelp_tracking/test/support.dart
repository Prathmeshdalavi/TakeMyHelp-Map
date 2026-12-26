import 'dart:async';

import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

final start = DateTime.utc(2026, 1, 1, 12);

const home = LatLng(19.076, 72.8777);
const away = LatLng(19.07, 72.869);
const nearer = LatLng(19.073, 72.873);

HelperFix fixAt(DateTime time, [LatLng position = away]) =>
    HelperFix(position: position, recordedAt: time);

RouteEstimate routeFrom(
  LatLng from, {
  int meters = 1400,
  Duration time = const Duration(minutes: 8),
}) => RouteEstimate(
  path: [from, home],
  remainingMeters: meters,
  remaining: time,
  computedAt: start,
);

TrackingSnapshot snapshot({
  String assignment = 'a',
  TrackingStage stage = TrackingStage.onTheWay,
  LatLng at = home,
  HelperFix? fix,
  RouteEstimate? route,
  bool sharing = true,
}) => TrackingSnapshot(
  assignmentId: assignment,
  stage: stage,
  home: at,
  helper: const HelperSummary(firstName: 'Sample'),
  fix: fix,
  route: route,
  helperSharing: sharing,
);

/// A source the test drives by hand.
class FakeSource implements TrackingSource {
  StreamController<TrackingUpdate>? _controller;
  int watches = 0;
  int retries = 0;
  bool retryFails = false;

  bool get listening => _controller?.hasListener ?? false;

  @override
  Stream<TrackingUpdate> watch() {
    watches++;
    return (_controller = StreamController<TrackingUpdate>(sync: true)).stream;
  }

  void send(
    TrackingSnapshot? data, [
    TrackingConnection connection = TrackingConnection.live,
  ]) => _controller!.add(TrackingUpdate(connection, data));

  void fail() => _controller!.addError(StateError('failed'));

  void close() => unawaited(_controller!.close());

  @override
  Future<void> retry() async {
    retries++;
    if (retryFails) throw StateError('still failing');
  }

  @override
  void dispose() {}
}
