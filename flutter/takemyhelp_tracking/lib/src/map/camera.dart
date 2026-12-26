import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

import 'map_surface.dart';

enum CameraMode { following, free }

/// A north-up box round some points. Not made for the date line.
@immutable
class _Box {
  const _Box(this.south, this.west, this.north, this.east);

  /// Never smaller than about 300 m, or a helper at the door would zoom the map in to the paving.
  factory _Box.around(List<LatLng> points) {
    var south = points.first.latitude;
    var north = south;
    var west = points.first.longitude;
    var east = west;
    for (final p in points) {
      south = math.min(south, p.latitude);
      north = math.max(north, p.latitude);
      west = math.min(west, p.longitude);
      east = math.max(east, p.longitude);
    }
    const least = 0.003;
    final lat = math.max(0, least - (north - south)) / 2;
    final lng = math.max(0, least - (east - west)) / 2;
    return _Box(south - lat, west - lng, north + lat, east + lng);
  }

  final double south;
  final double west;
  final double north;
  final double east;

  List<LatLng> get corners => [LatLng(south, west), LatLng(north, east)];

  bool holds(LatLng p) =>
      p.latitude >= south &&
      p.latitude <= north &&
      p.longitude >= west &&
      p.longitude <= east;

  /// Less than half as large both ways.
  bool muchSmallerThan(_Box other) =>
      north - south < (other.north - other.south) / 2 &&
      east - west < (other.east - other.west) / 2;
}

/// Who may move the camera. Once the customer touches the map, the app never moves it again until
/// they ask for the route.
///
/// While following, it frames what is new at once. For movement it refits only when a point leaves
/// what was framed, or everything fits in less than half of it, and at most once every
/// [refitEvery].
///
/// Where the sheet leaves too little map to frame the whole route, it keeps the helper in the middle.
class TrackingCamera extends ChangeNotifier {
  TrackingCamera({this._clock = DateTime.now});

  static const double margin = 48;

  /// Below this much uncovered height a route cannot be framed usefully.
  static const double cramped = 120;
  static const Duration refitEvery = Duration(seconds: 5);

  final DateTime Function() _clock;
  TrackingMapDriver? _driver;
  CameraMode _mode = CameraMode.following;
  CameraMode get mode => _mode;

  List<LatLng> _points = const [];
  String? _key;
  String? _framedKey;
  _Box? _framed;
  DateTime? _movedAt;
  Timer? _later;
  LatLng? _focus;
  LatLng? _centred;
  double _room = double.infinity;

  void attach(TrackingMapDriver driver) {
    _driver = driver;
    _framedKey = null;
    _consider();
  }

  void detach() {
    _driver = null;
    _later?.cancel();
  }

  /// The points worth seeing. [key] names what they are, and [focus] is the one that matters most.
  void offer(String key, List<LatLng> points, {LatLng? focus}) {
    _key = key;
    _points = points;
    _focus = focus;
    _consider();
  }

  void _consider() {
    final driver = _driver;
    final framed = _framed;
    if (driver == null || _mode == CameraMode.free || _points.isEmpty) return;
    if (_framedKey != _key || framed == null) return _fit(driver);
    final focus = _focus;
    final needed = _room < cramped && focus != null
        ? focus != _centred
        : !_points.every(framed.holds) ||
              _Box.around(_points).muchSmallerThan(framed);
    if (!needed) return;
    final wait = refitEvery - _clock().difference(_movedAt!);
    if (wait <= Duration.zero) return _fit(driver);
    // Nothing may be offered again, so look once more when the pause is over.
    _later ??= Timer(wait, () {
      _later = null;
      _consider();
    });
  }

  void _fit(TrackingMapDriver driver) {
    final box = _Box.around(_points);
    _framed = box;
    _framedKey = _key;
    _movedAt = _clock();
    _later?.cancel();
    _later = null;
    final focus = _focus;
    if (_room < cramped && focus != null) {
      _centred = focus;
      driver.center(focus);
    } else {
      driver.fit([
        ..._points,
        ...box.corners,
      ], (_room / 4).clamp(28.0, margin).toDouble());
    }
  }

  /// Whether the helper is on show now. Ask before the map is covered further.
  Future<bool> seesFocus() async {
    final focus = _focus;
    if (focus == null) return false;
    return await _driver?.sees(focus) ?? false;
  }

  /// The map now has [room] of uncovered height. While following, the route is framed again. A map
  /// the customer has moved is left alone, unless this hid a helper they could see ([wasSeen]):
  /// then it slides to them at the same zoom.
  Future<void> resized(double room, {bool wasSeen = false}) async {
    _room = room;
    if (_mode == CameraMode.following) {
      _framedKey = null;
      return _consider();
    }
    final focus = _focus;
    final driver = _driver;
    if (!wasSeen || focus == null || driver == null) return;
    if (!await driver.sees(focus)) await driver.center(focus);
  }

  /// The customer has taken control.
  void release() {
    if (_mode == CameraMode.free) return;
    _mode = CameraMode.free;
    _later?.cancel();
    _later = null;
    notifyListeners();
  }

  void showRoute() {
    _mode = CameraMode.following;
    _framedKey = null;
    _consider();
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

  @override
  void dispose() {
    _later?.cancel();
    super.dispose();
  }
}
