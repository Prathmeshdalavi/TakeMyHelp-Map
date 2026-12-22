import 'package:flutter/widgets.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'map_controller.dart';

/// Native Google map with TakeMyHelp defaults: no clutter, tap-to-select, camera-idle callback.
class TmhMapView extends StatefulWidget {
  const TmhMapView({
    super.key,
    required this.initialTarget,
    this.initialZoom = 15,
    this.markers = const {},
    this.polylines = const {},
    this.circles = const {},
    this.mapType = MapType.normal,
    this.myLocationEnabled = false,
    this.padding = EdgeInsets.zero,
    this.onMapCreated,
    this.onTap,
    this.onCameraIdle,
  });

  final LatLng initialTarget;
  final double initialZoom;
  final Set<Marker> markers;
  final Set<Polyline> polylines;
  final Set<Circle> circles;
  final MapType mapType;

  /// Shows the platform "blue dot". Only enable after location permission was granted.
  final bool myLocationEnabled;
  final EdgeInsets padding;
  final void Function(TmhMapController controller)? onMapCreated;
  final void Function(LatLng location)? onTap;

  /// Called when the camera stops moving, with the map centre and zoom.
  final void Function(LatLng center, double zoom)? onCameraIdle;

  @override
  State<TmhMapView> createState() => _TmhMapViewState();
}

class _TmhMapViewState extends State<TmhMapView> {
  CameraPosition? _camera;

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      initialCameraPosition: CameraPosition(target: widget.initialTarget, zoom: widget.initialZoom),
      markers: widget.markers,
      polylines: widget.polylines,
      circles: widget.circles,
      mapType: widget.mapType,
      myLocationEnabled: widget.myLocationEnabled,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      compassEnabled: false,
      padding: widget.padding,
      onMapCreated: (c) => widget.onMapCreated?.call(TmhMapController(c)),
      onTap: widget.onTap,
      onCameraMove: (p) => _camera = p,
      onCameraIdle: () {
        final c = _camera;
        if (c != null) widget.onCameraIdle?.call(c.target, c.zoom);
      },
    );
  }
}
