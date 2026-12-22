import 'dart:async';

import 'package:geolocator/geolocator.dart';

import 'polyline_codec.dart' show isValidCoordinate;

enum LocationPermissionState { granted, denied, deniedForever, serviceDisabled }

enum LocationFailure { permissionDenied, permissionDeniedForever, serviceDisabled, timeout, unavailable, invalid }

class LocationException implements Exception {
  const LocationException(this.failure, this.message);
  final LocationFailure failure;
  final String message;
  @override
  String toString() => 'LocationException($failure): $message';
}

class GeoFix {
  const GeoFix({required this.lat, required this.lng, required this.accuracy, required this.timestamp});
  final double lat;
  final double lng;
  final double accuracy;
  final DateTime timestamp;
}

/// Android foreground-service notice, required for updates while the app is in the background.
class ForegroundNotice {
  const ForegroundNotice({required this.title, required this.text});
  final String title;
  final String text;
}

/// Thin seam over the platform location plugin so the logic above it can be unit-tested.
abstract class LocationGateway {
  Future<LocationPermissionState> checkPermission();
  Future<LocationPermissionState> requestPermission();
  Future<GeoFix> currentPosition({Duration timeout = const Duration(seconds: 12)});
  Stream<GeoFix> positionStream({int distanceFilterMeters = 20, ForegroundNotice? foreground});
  Future<bool> openAppSettings();
}

class GeolocatorGateway implements LocationGateway {
  const GeolocatorGateway();

  LocationPermissionState _map(LocationPermission p) => switch (p) {
        LocationPermission.always || LocationPermission.whileInUse => LocationPermissionState.granted,
        LocationPermission.deniedForever => LocationPermissionState.deniedForever,
        _ => LocationPermissionState.denied,
      };

  GeoFix _fix(Position p) => GeoFix(lat: p.latitude, lng: p.longitude, accuracy: p.accuracy, timestamp: p.timestamp);

  @override
  Future<LocationPermissionState> checkPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return LocationPermissionState.serviceDisabled;
    return _map(await Geolocator.checkPermission());
  }

  @override
  Future<LocationPermissionState> requestPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return LocationPermissionState.serviceDisabled;
    return _map(await Geolocator.requestPermission());
  }

  @override
  Future<GeoFix> currentPosition({Duration timeout = const Duration(seconds: 12)}) async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(accuracy: LocationAccuracy.high, timeLimit: timeout),
    );
    return _fix(position);
  }

  @override
  Stream<GeoFix> positionStream({int distanceFilterMeters = 20, ForegroundNotice? foreground}) {
    final LocationSettings settings = foreground == null
        ? LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: distanceFilterMeters)
        : AndroidSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: distanceFilterMeters,
            foregroundNotificationConfig: ForegroundNotificationConfig(
              notificationTitle: foreground.title,
              notificationText: foreground.text,
              enableWakeLock: true,
            ),
          );
    return Geolocator.getPositionStream(locationSettings: settings).map(_fix);
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}

/// Permission-aware access to the device position.
class LocationService {
  LocationService([LocationGateway? gateway]) : gateway = gateway ?? const GeolocatorGateway();
  final LocationGateway gateway;

  /// Makes sure permission is granted, asking once if it has not been decided.
  Future<void> ensurePermission() async {
    var state = await gateway.checkPermission();
    if (state == LocationPermissionState.denied) state = await gateway.requestPermission();
    switch (state) {
      case LocationPermissionState.granted:
        return;
      case LocationPermissionState.serviceDisabled:
        throw const LocationException(LocationFailure.serviceDisabled, 'Turn on location services to continue.');
      case LocationPermissionState.deniedForever:
        throw const LocationException(
          LocationFailure.permissionDeniedForever,
          'Location is blocked. Enable it in the app settings.',
        );
      case LocationPermissionState.denied:
        throw const LocationException(LocationFailure.permissionDenied, 'Location permission is needed to continue.');
    }
  }

  /// One validated position fix.
  Future<GeoFix> locate() async {
    await ensurePermission();
    final GeoFix fix;
    try {
      fix = await gateway.currentPosition();
    } on TimeoutException {
      throw const LocationException(LocationFailure.timeout, 'Finding your location took too long.');
    } on LocationException {
      rethrow;
    } catch (_) {
      throw const LocationException(LocationFailure.unavailable, 'Your location is currently unavailable.');
    }
    if (!isValidCoordinate(fix.lat, fix.lng)) {
      throw const LocationException(LocationFailure.invalid, 'Received invalid coordinates.');
    }
    return fix;
  }
}
