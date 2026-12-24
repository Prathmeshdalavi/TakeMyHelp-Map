import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

import 'device_location.dart';
import 'location_picker_controller.dart';
import 'map_camera.dart';
import 'map_view.dart';
import 'markers.dart';

/// Lets the user choose a point by tapping, dragging the pin, or using the phone's position.
///
/// The app owns what happens next: [onChanged] reports the point and nothing is saved here.
/// Needs a bounded height.
class TmhLocationPicker extends StatefulWidget {
  const TmhLocationPicker({
    super.key,
    required this.host,
    required this.onChanged,
    this.value,
    this.initialCenter,
    this.enabled = true,
    this.locate,
    this.addressResolver,
    this.onAddress,
    this.onError,
    this.onOpenSettings,
    this.onOpenLocationSettings,
    this.surfaceBuilder,
  });

  final MapsHostApi host;
  final ValueChanged<LatLng> onChanged;

  /// The point already chosen, if any. The app owns it: a new value moves the pin and the camera, and
  /// null or an invalid point clears the selection. A value that did not change is not re-applied.
  final LatLng? value;

  /// Where the map opens while there is no [value], for example the middle of the served city. It
  /// is never selected or reported.
  final LatLng? initialCenter;
  final bool enabled;

  /// The app's own way to read the position. Defaults to [DeviceLocationService].
  final DeviceLocator? locate;

  /// See [AddressResolver]: optional, supplied by the app.
  final AddressResolver? addressResolver;
  final ValueChanged<String>? onAddress;
  final ValueChanged<MapsApiException>? onError;

  /// Opens the app's settings, when location is blocked or only approximate location is allowed.
  final Future<void> Function()? onOpenSettings;

  /// Opens the phone's location switch when location is turned off. Offered only for a
  /// [LocationException] with [LocationFailure.serviceDisabled].
  final Future<void> Function()? onOpenLocationSettings;
  final MapSurfaceBuilder? surfaceBuilder;

  @override
  State<TmhLocationPicker> createState() => _TmhLocationPickerState();
}

class _TmhLocationPickerState extends State<TmhLocationPicker> {
  static const _pin = 'selected';

  final MapsCameraController _camera = MapsCameraController();
  final MarkerController _markers = MarkerController();
  late final LocationPickerController _state = LocationPickerController(
    host: widget.host,
    locate: widget.locate,
    addressResolver: widget.addressResolver,
    onError: (e) => widget.onError?.call(e),
  );
  String? _reportedAddress;

  @override
  void initState() {
    super.initState();
    _state.addListener(_onState);
    final value = widget.value;
    if (value != null) unawaited(_state.select(value));
  }

  @override
  void didUpdateWidget(TmhLocationPicker old) {
    super.didUpdateWidget(old);
    final value = _usable(widget.value);
    final changed = widget.value != old.value;
    // A position read still running must not publish into a disabled picker, or over a new app value.
    // Cancelled here, not after the frame, so that it cannot slip in between.
    if (!widget.enabled || (changed && value != _state.value)) {
      _state.cancelLocationRequest(notify: false);
    }
    if (changed && value != null && value != _state.value) {
      // After the frame: selecting notifies listeners.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_state.select(value));
        unawaited(_camera.moveTo(value));
      });
    } else if (changed && value == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _usable(widget.value) == null) _state.clear();
      });
    }
    if (old.enabled != widget.enabled) _syncPin();
  }

  @override
  void dispose() {
    _state.removeListener(_onState);
    _state.dispose();
    _markers.dispose();
    super.dispose();
  }

  static LatLng? _usable(LatLng? at) => at != null && at.isValid ? at : null;

  void _syncPin() {
    final at = _state.value;
    _markers.replaceAll([
      if (at != null)
        MapsMarker(
          id: _pin,
          position: at,
          draggable: widget.enabled,
          onDragEnd: _choose,
        ),
    ]);
  }

  void _onState() {
    _syncPin();
    final address = _state.address;
    if (address != null && address != _reportedAddress) {
      widget.onAddress?.call(address);
    }
    _reportedAddress = address;
    setState(() {});
  }

  /// A choice made by the user: remember it and tell the app.
  void _choose(LatLng at) {
    if (!widget.enabled || !at.isValid || at == _state.value) return;
    unawaited(_state.select(at));
    widget.onChanged(at);
  }

  Future<void> _useCurrentLocation() async {
    final at = await _state.useCurrentLocation();
    if (at == null || !mounted || !widget.enabled) return;
    widget.onChanged(at);
    await _camera.moveTo(at, zoom: 16);
  }

  String get _serviceText => switch (_state.service) {
    ServiceState.idle => '',
    ServiceState.checking => 'Checking service area…',
    ServiceState.served => 'We serve this location',
    ServiceState.notServed => 'Outside the service area',
    ServiceState.failed => 'Service area could not be checked',
  };

  @override
  Widget build(BuildContext context) {
    final value = _state.value;
    final problem = _state.problem;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: TmhMapView(
            initialCenter:
                _usable(widget.value) ??
                _usable(widget.initialCenter) ??
                TmhMapView.defaultCenter,
            markers: _markers,
            camera: _camera,
            onTap: widget.enabled ? _choose : null,
            onError: widget.onError,
            surfaceBuilder: widget.surfaceBuilder ?? googleMapSurface,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (value == null)
                  const Text('Tap the map or use your current location.')
                else ...[
                  Text(
                    '${value.latitude.toStringAsFixed(5)}, '
                    '${value.longitude.toStringAsFixed(5)}',
                    style: theme.textTheme.titleSmall,
                  ),
                  if (_state.addressState == MapsAddressState.resolving)
                    const Text('Finding the address…'),
                  if (_state.address != null) Text(_state.address!),
                  if (_state.addressState == MapsAddressState.unavailable)
                    const Text('Address unavailable'),
                  Row(
                    children: [
                      Flexible(child: Text(_serviceText)),
                      if (_state.service == ServiceState.failed)
                        TextButton(
                          onPressed: _state.retry,
                          child: const Text('Try again'),
                        ),
                    ],
                  ),
                ],
                if (problem != null)
                  Text(
                    problem.message,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: widget.enabled && !_state.locating
                          ? _useCurrentLocation
                          : null,
                      icon: const Icon(Icons.my_location),
                      label: Text(
                        _state.locating
                            ? 'Finding you…'
                            : 'Use my current location',
                      ),
                    ),
                    if (problem?.failure == LocationFailure.deniedForever ||
                        problem?.failure == LocationFailure.reducedAccuracy)
                      TextButton(
                        onPressed: () async {
                          await (widget.onOpenSettings?.call() ??
                              const DeviceLocationService().openSettings());
                        },
                        child: const Text('Open settings'),
                      ),
                    if (problem?.failure == LocationFailure.serviceDisabled)
                      TextButton(
                        onPressed: () async {
                          await (widget.onOpenLocationSettings?.call() ??
                              const DeviceLocationService()
                                  .openLocationSettings());
                        },
                        child: const Text('Turn on location'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
