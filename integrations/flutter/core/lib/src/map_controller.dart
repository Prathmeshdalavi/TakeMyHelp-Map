import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Camera helpers around [GoogleMapController].
class TmhMapController {
  TmhMapController(this._controller);
  final GoogleMapController _controller;

  Future<void> animateTo(LatLng target, {double zoom = 15}) =>
      _controller.animateCamera(CameraUpdate.newLatLngZoom(target, zoom));

  /// Fits all [points] on screen. Does nothing for an empty list.
  Future<void> fitBounds(List<LatLng> points, {double padding = 64}) async {
    if (points.isEmpty) return;
    if (points.length == 1) return animateTo(points.first);
    var south = points.first.latitude, north = south;
    var west = points.first.longitude, east = west;
    for (final p in points) {
      if (p.latitude < south) south = p.latitude;
      if (p.latitude > north) north = p.latitude;
      if (p.longitude < west) west = p.longitude;
      if (p.longitude > east) east = p.longitude;
    }
    await _controller.animateCamera(
      CameraUpdate.newLatLngBounds(LatLngBounds(southwest: LatLng(south, west), northeast: LatLng(north, east)), padding),
    );
  }

  void dispose() => _controller.dispose();
}
