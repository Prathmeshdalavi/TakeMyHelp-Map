import 'dart:math' as math;

import 'location_service.dart';

/// Decides when a new position is worth sending, to save battery, data and API cost.
///
/// A fix is published when it moved at least [minDistanceMeters] **or** [interval] has elapsed
/// since the last published fix. The interval is shorter while a job is active.
class LocationThrottle {
  LocationThrottle({
    this.minDistanceMeters = 20,
    this.activeInterval = const Duration(seconds: 5),
    this.idleInterval = const Duration(seconds: 30),
  });

  final double minDistanceMeters;
  final Duration activeInterval;
  final Duration idleInterval;

  bool active = false;
  GeoFix? _last;

  bool shouldPublish(GeoFix fix) {
    final last = _last;
    if (last == null) return true;
    final elapsed = fix.timestamp.difference(last.timestamp);
    final moved = distanceMeters(last.lat, last.lng, fix.lat, fix.lng);
    final limit = active ? activeInterval : idleInterval;
    return moved >= minDistanceMeters && elapsed >= const Duration(seconds: 1) || elapsed >= limit;
  }

  void markPublished(GeoFix fix) => _last = fix;

  void reset() => _last = null;
}

/// Great-circle distance in metres.
double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371008.8;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final h = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.min(1.0, math.sqrt(h)));
}
