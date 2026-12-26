import 'package:flutter/foundation.dart';
import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

import 'map_surface.dart';

enum CameraMode { following, free }

/// Who may move the camera. Once the customer touches the map, the app never moves it again until
/// they ask for the route.
///
/// While following, the route is framed when something new appears on it. Refitting as the helper
/// moves comes with Phase 4.
class TrackingCamera extends ChangeNotifier {
  static const double margin = 48;

  TrackingMapDriver? _driver;
  CameraMode _mode = CameraMode.following;
  CameraMode get mode => _mode;

  List<LatLng> _points = const [];
  String? _framed;

  void attach(TrackingMapDriver driver) {
    _driver = driver;
    _framed = null;
    _frame();
  }

  void detach() => _driver = null;

  /// The points worth seeing. [key] names what they are: the same key is framed only once, so that
  /// movement does not move the camera.
  void offer(String key, List<LatLng> points) {
    _points = points;
    if (_key == key) return;
    _key = key;
    _frame();
  }

  String? _key;

  void _frame() {
    final driver = _driver;
    if (driver == null || _mode == CameraMode.free || _points.isEmpty) return;
    if (_framed == _key) return;
    _framed = _key;
    driver.fit(_points, margin);
  }

  /// The customer has taken control.
  void release() {
    if (_mode == CameraMode.free) return;
    _mode = CameraMode.free;
    notifyListeners();
  }

  void showRoute() {
    _mode = CameraMode.following;
    _framed = null;
    _frame();
    notifyListeners();
  }

  void zoomIn() {
    release();
    _driver?.zoomIn();
  }

  void zoomOut() {
    release();
    _driver?.zoomOut();
  }

  void lookAt(LatLng point) {
    release();
    _driver?.center(point, zoom: 16);
  }
}
