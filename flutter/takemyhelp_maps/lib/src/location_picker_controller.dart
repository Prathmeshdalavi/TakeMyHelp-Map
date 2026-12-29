import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

import 'device_location.dart';
import 'serviceability.dart';

/// Turns a point into an address. **Not part of contract version 1**: the host API has no address
/// path, so an app that has its own way to do this may pass it in.
typedef AddressResolver = Future<String?> Function(LatLng at);

enum ServiceState { idle, checking, served, notServed, failed }

enum MapsAddressState { none, resolving, resolved, unavailable }

/// The state of one location selection.
class LocationPickerController extends ChangeNotifier {
  LocationPickerController({
    required MapsHostApi host,
    DeviceLocator? locate,
    this.addressResolver,
    this.onError,
  }) : _serviceability = ServiceabilityClient(host),
       _locate = locate ?? const DeviceLocationService().locate;

  final ServiceabilityClient _serviceability;
  final DeviceLocator _locate;
  final AddressResolver? addressResolver;
  final ValueChanged<MapsApiException>? onError;

  LatLng? _value;
  ServiceState _service = ServiceState.idle;
  MapsAddressState _addressState = MapsAddressState.none;
  String? _address;
  LocationException? _problem;
  bool _locating = false;
  bool _disposed = false;
  // Answers for an older selection are dropped.
  int _selection = 0;
  int _serviceRequest = 0;
  // A position read is published only if nothing newer happened while it was running.
  int _locationRequest = 0;

  LatLng? get value => _value;
  ServiceState get service => _service;
  MapsAddressState get addressState => _addressState;
  String? get address => _address;
  LocationException? get problem => _problem;
  bool get locating => _locating;

  /// Selects [at] and completes when the answers about it have arrived. A selection made meanwhile
  /// replaces it, so there is no need to wait. Also abandons a position read still running.
  ///
  /// Returns false, keeping the selection, for an invalid or unchanged point.
  Future<bool> select(LatLng at) async {
    if (!at.isValid) return false;
    final wasLocating = _locating;
    cancelLocationRequest(notify: false);
    if (at == _value) {
      if (wasLocating) _notify();
      return false;
    }
    _value = at;
    _problem = null;
    _address = null;
    final selection = ++_selection;
    _service = ServiceState.checking;
    _addressState = addressResolver == null
        ? MapsAddressState.none
        : MapsAddressState.resolving;
    _notify();
    await Future.wait([
      _checkService(at, selection),
      _resolveAddress(at, selection),
    ]);
    return true;
  }

  /// Abandons a position read still running: whatever it returns later is ignored.
  void cancelLocationRequest({bool notify = true}) {
    _locationRequest++;
    if (!_locating) return;
    _locating = false;
    if (notify) _notify();
  }

  /// Forgets the selection, when the app has reset its own value.
  void clear() {
    cancelLocationRequest();
    if (_value == null) return;
    _selection++;
    _value = null;
    _address = null;
    _problem = null;
    _service = ServiceState.idle;
    _addressState = MapsAddressState.none;
    _notify();
  }

  /// Asks again about the current point, after a failure.
  Future<void> retry() async {
    final at = _value;
    if (at == null) return;
    _service = ServiceState.checking;
    _notify();
    await _checkService(at, _selection);
  }

  /// Selects the phone's position and returns it as soon as it is known, without waiting for the
  /// service area or address. Returns null when it could not be read, or when something newer (a
  /// selection, a reset or [cancelLocationRequest]) made the reading obsolete.
  Future<LatLng?> useCurrentLocation() async {
    if (_locating) return null;
    final request = ++_locationRequest;
    bool obsolete() => _disposed || request != _locationRequest;
    _locating = true;
    _problem = null;
    _notify();
    try {
      final at = await _locate();
      if (obsolete()) return null;
      if (!at.isValid) throw const FormatException('invalid position');
      _locating = false;
      unawaited(select(at));
      _notify();
      return at;
    } catch (error) {
      if (obsolete()) return null;
      _locating = false;
      // An app-supplied locator may throw its own errors.
      _problem = error is LocationException
          ? error
          : const LocationException(
              LocationFailure.unavailable,
              'Could not get your location. Try again.',
            );
      _notify();
      return null;
    }
  }

  Future<void> _checkService(LatLng at, int selection) async {
    final request = ++_serviceRequest;
    bool obsolete() =>
        _disposed || selection != _selection || request != _serviceRequest;
    try {
      final served = await _serviceability.isServiceable(at);
      if (obsolete()) return;
      _service = served ? ServiceState.served : ServiceState.notServed;
    } on MapsApiException catch (error) {
      if (obsolete()) return;
      _service = ServiceState.failed;
      onError?.call(error);
    }
    _notify();
  }

  Future<void> _resolveAddress(LatLng at, int selection) async {
    final resolver = addressResolver;
    if (resolver == null) return;
    String? found;
    try {
      found = await resolver(at);
    } catch (_) {
      found = null;
    }
    if (_disposed || selection != _selection) return;
    _address = found;
    _addressState = found == null
        ? MapsAddressState.unavailable
        : MapsAddressState.resolved;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
