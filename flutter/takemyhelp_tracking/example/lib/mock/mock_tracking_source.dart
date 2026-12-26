import 'dart:async';
import 'dart:math' as math;

import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

import 'mumbai_route.dart';

/// The situations the example can show.
enum MockScenario {
  journey,
  waiting,
  signalLost,
  stoppedSharing,
  networkDrop,
  noRoute,
  cancelled,
  failure,
  neverLoads,
}

/// SAMPLE DATA. Plays one scenario, a step every [interval].
class MockTrackingSource implements TrackingSource {
  MockTrackingSource(
    this.scenario, {
    this.interval = const Duration(seconds: 3),
    this.steps = 20,
    this._clock = DateTime.now,
  });

  final MockScenario scenario;
  final Duration interval;

  /// How many steps the journey takes from start to home.
  final int steps;
  final DateTime Function() _clock;

  StreamController<TrackingUpdate>? _controller;
  Timer? _timer;
  int _step = 0;
  bool _retried = false;
  HelperFix? _lastFix;

  /// From this step on, the scenario's trouble starts.
  static const int troubleAt = 3;

  @override
  Stream<TrackingUpdate> watch() {
    _close();
    final controller = StreamController<TrackingUpdate>(
      onCancel: () => _timer?.cancel(),
    );
    _controller = controller;
    if (scenario != MockScenario.neverLoads || _retried) {
      _emit();
      _timer = Timer.periodic(interval, (_) {
        _step++;
        _emit();
      });
    }
    return controller.stream;
  }

  @override
  Future<void> retry() async {
    _retried = true;
    _step = 0;
    _lastFix = null;
  }

  @override
  void dispose() => _close();

  void _close() {
    _timer?.cancel();
    unawaited(_controller?.close());
    _controller = null;
  }

  void _emit() {
    final controller = _controller;
    if (controller == null || controller.isClosed) return;
    final trouble = _step >= troubleAt;
    switch (scenario) {
      case MockScenario.waiting:
        controller.add(_update(TrackingStage.assigned, withPosition: false));
      case MockScenario.signalLost when trouble:
        // No news at all: the last position ages.
        return;
      case MockScenario.stoppedSharing when trouble:
        controller.add(
          _update(TrackingStage.onTheWay, withPosition: false, sharing: false),
        );
      case MockScenario.networkDrop when trouble && _step < troubleAt * 2:
        controller.add(const TrackingUpdate(TrackingConnection.offline));
      case MockScenario.networkDrop when _step == troubleAt * 2:
        controller.add(const TrackingUpdate(TrackingConnection.reconnecting));
      case MockScenario.cancelled when trouble:
        controller.add(_update(TrackingStage.cancelled, withPosition: false));
        _timer?.cancel();
      case MockScenario.failure when trouble && !_retried:
        controller.addError(StateError('Sample failure'));
        _timer?.cancel();
      default:
        final arrived = _step >= steps;
        controller.add(
          _update(arrived ? TrackingStage.arrived : TrackingStage.onTheWay),
        );
        if (arrived) _timer?.cancel();
    }
  }

  TrackingUpdate _update(
    TrackingStage stage, {
    bool withPosition = true,
    bool sharing = true,
  }) {
    final now = _clock();
    final rest = _restOfRoute(math.min(_step / steps, 1));
    if (withPosition) {
      _lastFix = HelperFix(
        position: rest.first,
        recordedAt: now,
        headingDegrees: rest.length < 2 ? null : _bearing(rest[0], rest[1]),
      );
    }
    final meters = _length(rest).round();
    final routed =
        withPosition &&
        scenario != MockScenario.noRoute &&
        stage == TrackingStage.onTheWay;
    return TrackingUpdate(
      TrackingConnection.live,
      TrackingSnapshot(
        assignmentId: 'sample-assignment',
        stage: stage,
        home: sampleRoute.last,
        addressLabel: 'Sample address',
        helper: const HelperSummary(
          firstName: 'Ravi',
          rating: 4.8,
          serviceName: 'Home cleaning',
        ),
        fix: withPosition ? _lastFix : null,
        route: routed
            ? RouteEstimate(
                path: rest,
                remainingMeters: meters,
                // A sample speed of 4 metres a second.
                remaining: Duration(seconds: meters ~/ 4),
                computedAt: now,
              )
            : null,
        helperSharing: sharing,
      ),
    );
  }

  /// The route from the point [fraction] of the way along it.
  static List<LatLng> _restOfRoute(double fraction) {
    var skip = _length(sampleRoute) * fraction;
    for (var i = 0; i < sampleRoute.length - 1; i++) {
      final from = sampleRoute[i];
      final to = sampleRoute[i + 1];
      final leg = _distance(from, to);
      if (skip < leg) {
        final t = skip / leg;
        return [
          LatLng(
            from.latitude + (to.latitude - from.latitude) * t,
            from.longitude + (to.longitude - from.longitude) * t,
          ),
          ...sampleRoute.sublist(i + 1),
        ];
      }
      skip -= leg;
    }
    return [sampleRoute.last];
  }

  static double _length(List<LatLng> path) => [
    for (var i = 0; i < path.length - 1; i++) _distance(path[i], path[i + 1]),
  ].fold(0, (a, b) => a + b);

  // Flat-earth approximation, close enough over a few kilometres of sample data.
  static (double, double) _metres(LatLng a, LatLng b) {
    const perDegree = 111320.0;
    return (
      (b.longitude - a.longitude) *
          perDegree *
          math.cos(a.latitude * math.pi / 180),
      (b.latitude - a.latitude) * perDegree,
    );
  }

  static double _distance(LatLng a, LatLng b) {
    final (east, north) = _metres(a, b);
    return math.sqrt(east * east + north * north);
  }

  static double _bearing(LatLng a, LatLng b) {
    final (east, north) = _metres(a, b);
    return (math.atan2(east, north) * 180 / math.pi + 360) % 360;
  }
}
