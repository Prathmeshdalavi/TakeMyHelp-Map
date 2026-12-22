import 'dart:async';

import 'package:takemyhelp_maps_core/takemyhelp_maps_core.dart';

/// Streams the worker's position and hands throttled fixes to the host's [publish] callback.
///
/// How a fix reaches the backend (REST, WebSocket, ...) is the host's decision; this class only
/// decides *when* a fix is worth sending. Starting requires location permission.
class WorkerLocationPublisher {
  WorkerLocationPublisher({
    required this.publish,
    LocationService? location,
    LocationThrottle? throttle,
    this.foreground,
    this.onError,
  })  : location = location ?? LocationService(),
        throttle = throttle ?? LocationThrottle();

  final Future<void> Function(GeoFix fix) publish;
  final LocationService location;
  final LocationThrottle throttle;

  /// Android foreground notice. Provide it to keep updates flowing with the screen off.
  final ForegroundNotice? foreground;
  final void Function(Object error)? onError;

  StreamSubscription<GeoFix>? _sub;
  bool get isRunning => _sub != null;

  /// Switches to the faster update interval while the worker has a live visit.
  void setActive(bool active) => throttle.active = active;

  Future<void> start() async {
    if (_sub != null) return;
    await location.ensurePermission(); // throws LocationException
    _sub = location.gateway
        .positionStream(foreground: foreground)
        .listen(_onFix, onError: (Object e) => onError?.call(e));
  }

  Future<void> _onFix(GeoFix fix) async {
    if (!isValidCoordinate(fix.lat, fix.lng) || !throttle.shouldPublish(fix)) return;
    throttle.markPublished(fix);
    try {
      await publish(fix);
    } catch (e) {
      throttle.reset(); // retry on the next fix instead of silently dropping updates
      onError?.call(e);
    }
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    throttle.reset();
  }
}
