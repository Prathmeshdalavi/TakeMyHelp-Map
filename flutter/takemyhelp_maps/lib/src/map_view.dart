import 'dart:async';

import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:material_ui/material_ui.dart';
import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

import 'map_camera.dart';
import 'markers.dart';

/// Everything a map surface needs. Tests replace the surface; apps do not have to.
class MapSurfaceConfig {
  const MapSurfaceConfig({
    required this.initialCenter,
    required this.initialZoom,
    required this.markers,
    required this.myLocationEnabled,
    required this.onReady,
    required this.onTap,
    required this.onCameraMoved,
  });

  final LatLng initialCenter;
  final double initialZoom;
  final Set<gm.Marker> markers;
  final bool myLocationEnabled;
  final ValueChanged<CameraDriver> onReady;
  final ValueChanged<LatLng>? onTap;
  final void Function(LatLng center, double zoom) onCameraMoved;
}

typedef MapSurfaceBuilder = Widget Function(
  BuildContext context,
  MapSurfaceConfig config,
);

/// The native map.
Widget googleMapSurface(BuildContext context, MapSurfaceConfig config) {
  return gm.GoogleMap(
    initialCameraPosition: gm.CameraPosition(
      target: gm.LatLng(
        config.initialCenter.latitude,
        config.initialCenter.longitude,
      ),
      zoom: config.initialZoom,
    ),
    markers: config.markers,
    myLocationEnabled: config.myLocationEnabled,
    myLocationButtonEnabled: false,
    zoomControlsEnabled: false,
    mapToolbarEnabled: false,
    onMapCreated: (c) => config.onReady(GoogleCameraDriver(c)),
    onTap: config.onTap == null
        ? null
        : (p) => config.onTap!(LatLng(p.latitude, p.longitude)),
    onCameraMove: (p) => config.onCameraMoved(
      LatLng(p.target.latitude, p.target.longitude),
      p.zoom,
    ),
  );
}

/// An interactive map with markers, zoom buttons, and loading and error states. Fills its parent.
///
/// Limit: the plugin gives Dart no error for a rejected API key. The error state here covers a map
/// that never reports itself ready. Key problems have to be checked on a device.
class TmhMapView extends StatefulWidget {
  const TmhMapView({
    super.key,
    this.initialCenter = defaultCenter,
    this.initialZoom = 14,
    this.markers,
    this.camera,
    this.onTap,
    this.onError,
    this.myLocationEnabled = false,
    this.showZoomControls = true,
    this.loadTimeout = const Duration(seconds: 15),
    this.surfaceBuilder = googleMapSurface,
  });

  /// Mumbai, used only until a better centre is known.
  static const LatLng defaultCenter = LatLng(19.076, 72.8777);

  final LatLng initialCenter;
  final double initialZoom;
  final MarkerController? markers;
  final MapsCameraController? camera;
  final ValueChanged<LatLng>? onTap;
  final ValueChanged<MapsApiException>? onError;

  /// The platform's blue dot. Enable only once location permission has been given.
  final bool myLocationEnabled;
  final bool showZoomControls;
  final Duration loadTimeout;
  final MapSurfaceBuilder surfaceBuilder;

  @override
  State<TmhMapView> createState() => _TmhMapViewState();
}

class _TmhMapViewState extends State<TmhMapView> {
  late MapsCameraController _camera = widget.camera ?? MapsCameraController();
  Timer? _timer;
  CameraDriver? _driver;
  late LatLng _lastCenter = widget.initialCenter;
  late double _lastZoom = widget.initialZoom;
  bool _ready = false;
  bool _failed = false;
  int _attempt = 0;
  Set<gm.Marker> _markers = const {};
  // The native map reads its starting point once, when it is created.
  late LatLng _startCenter = widget.initialCenter;

  @override
  void initState() {
    super.initState();
    widget.markers?.addListener(_syncMarkers);
    _markers = _buildMarkers();
    _startTimer();
  }

  @override
  void didUpdateWidget(TmhMapView old) {
    super.didUpdateWidget(old);
    if (old.markers != widget.markers) {
      old.markers?.removeListener(_syncMarkers);
      widget.markers?.addListener(_syncMarkers);
      _markers = _buildMarkers();
    }
    if (old.camera != widget.camera) _replaceCamera();
  }

  /// Hands the live map over to the new controller.
  void _replaceCamera() {
    final driver = _driver;
    if (driver != null) _camera.detach(driver);
    _camera = widget.camera ?? MapsCameraController();
    if (driver != null) {
      _camera.attach(driver, center: _lastCenter, zoom: _lastZoom);
    }
  }

  void _onCameraMoved(LatLng center, double zoom) {
    _lastCenter = center;
    _lastZoom = zoom;
    _camera.onMoved(center, zoom);
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.markers?.removeListener(_syncMarkers);
    // The GoogleMap widget disposes its own native controller.
    if (_driver != null) _camera.detach(_driver);
    super.dispose();
  }

  Set<gm.Marker> _buildMarkers() => {
    for (final m in widget.markers?.markers ?? const <MapsMarker>[])
      m.toGoogle(),
  };

  // Rebuilt only when the controller says something changed, not on every frame.
  void _syncMarkers() => setState(() => _markers = _buildMarkers());

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer(widget.loadTimeout, () {
      if (!mounted || _ready) return;
      setState(() => _failed = true);
      widget.onError?.call(
        const MapsApiException(0, 'MAP_LOAD_FAILED', 'The map did not load.'),
      );
    });
  }

  void _onReady(CameraDriver driver) {
    if (!mounted) return;
    _timer?.cancel();
    _driver = driver;
    _lastCenter = _startCenter;
    _lastZoom = widget.initialZoom;
    _camera.attach(driver, center: _lastCenter, zoom: _lastZoom);
    setState(() {
      _ready = true;
      _failed = false;
    });
  }

  void _retry() {
    setState(() {
      _failed = false;
      _attempt++;
      _startCenter = widget.initialCenter;
      _driver = null;
    });
    _startTimer();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_failed) {
      return ColoredBox(
        color: theme.colorScheme.surfaceContainerHighest,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('The map could not load'),
              TextButton(onPressed: _retry, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }
    return Stack(
      children: [
        Positioned.fill(
          child: KeyedSubtree(
            key: ValueKey(_attempt),
            child: widget.surfaceBuilder(
              context,
              MapSurfaceConfig(
                initialCenter: _startCenter,
                initialZoom: widget.initialZoom,
                markers: _markers,
                myLocationEnabled: widget.myLocationEnabled,
                onReady: _onReady,
                onTap: widget.onTap,
                onCameraMoved: _onCameraMoved,
              ),
            ),
          ),
        ),
        if (!_ready)
          const Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: CircularProgressIndicator(semanticsLabel: 'Loading map'),
              ),
            ),
          ),
        if (_ready && widget.showZoomControls)
          Positioned(
            right: 8,
            bottom: 8,
            child: Material(
              elevation: 2,
              borderRadius: BorderRadius.circular(12),
              child: Column(
                children: [
                  IconButton(
                    tooltip: 'Zoom in',
                    onPressed: _camera.zoomIn,
                    icon: const Icon(Icons.add),
                  ),
                  IconButton(
                    tooltip: 'Zoom out',
                    onPressed: _camera.zoomOut,
                    icon: const Icon(Icons.remove),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
