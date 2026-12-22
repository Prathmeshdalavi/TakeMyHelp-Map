import 'dart:async';
import 'dart:math' as math;

import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

/// The few camera operations used, so that they can be tested without a native map.
abstract interface class CameraDriver {
  Future<void> animate(gm.CameraUpdate update);
}

class GoogleCameraDriver implements CameraDriver {
  const GoogleCameraDriver(this.controller);

  final gm.GoogleMapController controller;

  @override
  Future<void> animate(gm.CameraUpdate update) =>
      controller.animateCamera(update);
}

/// Moves and zooms the camera. Safe to call before the map exists and after it is gone.
class MapsCameraController {
  CameraDriver? _driver;
  LatLng? _center;
  double? _zoom;
  // A move asked for before the map existed.
  (LatLng, double?)? _pending;

  bool get isAttached => _driver != null;

  /// Where the camera last was, as reported by the map.
  LatLng? get center => _center;

  void attach(CameraDriver driver, {LatLng? center, double? zoom}) {
    _driver = driver;
    _center = center;
    _zoom = zoom;
    final pending = _pending;
    _pending = null;
    if (pending != null) unawaited(moveTo(pending.$1, zoom: pending.$2));
  }

  /// With [driver], detaches only if that is still the attached one.
  void detach([CameraDriver? driver]) {
    if (driver == null || identical(driver, _driver)) _driver = null;
  }

  void onMoved(LatLng center, double zoom) {
    _center = center;
    _zoom = zoom;
  }

  /// Does nothing when the camera is already there. Before the map exists, the move waits for it.
  Future<void> moveTo(LatLng target, {double? zoom}) async {
    final driver = _driver;
    if (!target.isValid) return;
    if (driver == null) {
      _pending = (target, zoom);
      return;
    }
    final at = _center;
    if (at != null &&
        (at.latitude - target.latitude).abs() < 1e-6 &&
        (at.longitude - target.longitude).abs() < 1e-6 &&
        (zoom == null || zoom == _zoom)) {
      return;
    }
    final position = gm.LatLng(target.latitude, target.longitude);
    await driver.animate(
      zoom == null
          ? gm.CameraUpdate.newLatLng(position)
          : gm.CameraUpdate.newLatLngZoom(position, zoom),
    );
  }

  Future<void> zoomIn() async => _driver?.animate(gm.CameraUpdate.zoomIn());
  Future<void> zoomOut() async => _driver?.animate(gm.CameraUpdate.zoomOut());

  /// Frames all valid points.
  Future<void> fit(Iterable<LatLng> points, {double padding = 56}) async {
    final driver = _driver;
    final valid = points.where((p) => p.isValid).toList();
    if (driver == null || valid.isEmpty) return;
    if (valid.length == 1) return moveTo(valid.first);
    final latitudes = valid.map((p) => p.latitude);
    final longitudes = valid.map((p) => p.longitude);
    await driver.animate(
      gm.CameraUpdate.newLatLngBounds(
        gm.LatLngBounds(
          southwest: gm.LatLng(
            latitudes.reduce(math.min),
            longitudes.reduce(math.min),
          ),
          northeast: gm.LatLng(
            latitudes.reduce(math.max),
            longitudes.reduce(math.max),
          ),
        ),
        padding,
      ),
    );
  }
}
