import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

import '../state/view_state.dart';
import 'map_surface.dart';
import 'marker_icons.dart';

/// The mock-up's map: grey ground, white roads, nothing else that competes with the route and the
/// two markers. Street names stay, quietly, so that the customer can tell where the helper is.
const _style =
    '[{"elementType":"geometry","stylers":[{"color":"#ececec"}]},'
    '{"elementType":"labels.icon","stylers":[{"visibility":"off"}]},'
    '{"elementType":"labels.text.fill","stylers":[{"color":"#696969"}]},'
    '{"elementType":"labels.text.stroke","stylers":[{"color":"#ececec"}]},'
    '{"featureType":"poi","stylers":[{"visibility":"off"}]},'
    '{"featureType":"transit","stylers":[{"visibility":"off"}]},'
    '{"featureType":"road","elementType":"geometry","stylers":[{"color":"#ffffff"}]},'
    '{"featureType":"water","elementType":"geometry","stylers":[{"color":"#dcdcdc"}]}]';

/// The native map. The only file that builds `GoogleMap`.
///
/// The plugin gives Dart no error for a rejected key: check keys on a device.
Widget googleTrackingMap(
  BuildContext context,
  TrackingMapData data,
  ValueChanged<TrackingMapDriver> onReady,
) => _GoogleTrackingMap(data: data, onReady: onReady);

class _GoogleTrackingMap extends StatefulWidget {
  const _GoogleTrackingMap({required this.data, required this.onReady});

  final TrackingMapData data;
  final ValueChanged<TrackingMapDriver> onReady;

  @override
  State<_GoogleTrackingMap> createState() => _GoogleTrackingMapState();
}

class _GoogleTrackingMapState extends State<_GoogleTrackingMap> {
  Future<MarkerIcons>? _drawing;
  MarkerIcons? _icons;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _drawing ??=
        MarkerIcons.draw(
          widget.data.theme,
          MediaQuery.devicePixelRatioOf(context),
        ).then((icons) {
          if (mounted) setState(() => _icons = icons);
          return icons;
        });
  }

  static gm.LatLng _point(LatLng p) => gm.LatLng(p.latitude, p.longitude);

  Set<gm.Marker> _markers() {
    final data = widget.data;
    final icons = _icons;
    if (icons == null) return const {};
    final home = data.home;
    final helper = data.helper;
    final style = data.helperStyle;
    return {
      if (home != null)
        gm.Marker(
          markerId: const gm.MarkerId('home'),
          position: _point(home),
          icon: icons.home,
          consumeTapEvents: true,
          zIndexInt: 1,
        ),
      if (helper != null && style != HelperMarkerStyle.hidden)
        gm.Marker(
          markerId: const gm.MarkerId('helper'),
          position: _point(helper),
          icon: style == HelperMarkerStyle.live
              ? icons.helper
              : icons.helperStale,
          alpha: data.helperOpacity.clamp(0.0, 1.0),
          anchor: const Offset(0.5, 0.5),
          rotation: data.heading,
          flat: true,
          consumeTapEvents: true,
          zIndexInt: 2,
        ),
    };
  }

  Set<gm.Polyline> _lines() {
    final data = widget.data;
    if (data.route.isEmpty) return const {};
    final points = [for (final p in data.route) _point(p)];
    return {
      gm.Polyline(
        polylineId: const gm.PolylineId('casing'),
        points: points,
        color: data.theme.surface,
        width: 9,
        zIndex: 1,
      ),
      gm.Polyline(
        polylineId: const gm.PolylineId('route'),
        points: points,
        color: data.routeDimmed
            ? data.theme.ink.withValues(alpha: 0.4)
            : data.theme.primary,
        width: 5,
        zIndex: 2,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final start = data.home;
    // The native map reads its starting point once, so wait until there is one.
    if (start == null) return const SizedBox.expand();
    return gm.GoogleMap(
      // Flat, as in the mock-up: up close, buildings would turn parts of the map darker.
      buildingsEnabled: false,
      initialCameraPosition: gm.CameraPosition(target: _point(start), zoom: 15),
      style: _style,
      padding: data.padding,
      markers: _markers(),
      polylines: _lines(),
      myLocationEnabled: data.showMyLocation,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      compassEnabled: false,
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
      onMapCreated: (c) => widget.onReady(_GoogleDriver(c)),
    );
  }
}

class _GoogleDriver implements TrackingMapDriver {
  const _GoogleDriver(this.controller);

  final gm.GoogleMapController controller;

  // Camera calls fail if the map is not laid out yet or has just gone. Neither matters.
  Future<void> _move(gm.CameraUpdate update) async {
    try {
      await controller.animateCamera(update);
    } catch (_) {}
  }

  @override
  Future<void> fit(List<LatLng> points, double margin) async {
    if (points.isEmpty) return;
    final latitudes = points.map((p) => p.latitude);
    final longitudes = points.map((p) => p.longitude);
    final southWest = gm.LatLng(
      latitudes.reduce(math.min),
      longitudes.reduce(math.min),
    );
    final northEast = gm.LatLng(
      latitudes.reduce(math.max),
      longitudes.reduce(math.max),
    );
    if (southWest == northEast) return center(points.first, zoom: 15);
    await _move(
      gm.CameraUpdate.newLatLngBounds(
        gm.LatLngBounds(southwest: southWest, northeast: northEast),
        margin,
      ),
    );
  }

  @override
  Future<void> center(LatLng point, {double? zoom}) {
    final target = gm.LatLng(point.latitude, point.longitude);
    return _move(
      zoom == null
          ? gm.CameraUpdate.newLatLng(target)
          : gm.CameraUpdate.newLatLngZoom(target, zoom),
    );
  }

  @override
  Future<bool> sees(LatLng point) async {
    try {
      final region = await controller.getVisibleRegion();
      return region.contains(gm.LatLng(point.latitude, point.longitude));
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> zoomIn() => _move(gm.CameraUpdate.zoomIn());

  @override
  Future<void> zoomOut() => _move(gm.CameraUpdate.zoomOut());
}
