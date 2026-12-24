import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

/// Where the phone is now. An app may pass its own function instead of [DeviceLocationService].
typedef DeviceLocator = Future<LatLng> Function();

enum LocationFailure {
  serviceDisabled,
  denied,
  deniedForever,
  inaccurate,
  unavailable,

  /// Only the approximate location is allowed. Unlike [inaccurate], the settings can fix this.
  reducedAccuracy,
}

/// A failure to read the position, with words the user can act on.
class LocationException implements Exception {
  const LocationException(this.failure, this.message);

  final LocationFailure failure;
  final String message;

  @override
  String toString() => 'LocationException(${failure.name}): $message';
}

/// The platform calls used, so that everything above them can be tested without a phone.
class LocationPlatform {
  const LocationPlatform();

  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();
  Future<Position> currentPosition(LocationSettings settings) =>
      Geolocator.getCurrentPosition(locationSettings: settings);
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  /// Reads which permission was given. Asks the user nothing.
  Future<LocationAccuracyStatus> accuracyStatus() =>
      Geolocator.getLocationAccuracy();
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}

/// One permission-aware position fix, while the app is in use. No background access, no tracking.
///
/// Same rules as the customer app's own location service.
class DeviceLocationService {
  const DeviceLocationService([this._platform = const LocationPlatform()]);

  /// A wider reading (Android's "approximate" permission, or a poor fix) could name the wrong area.
  static const double worstAccuracyMetres = 500;
  static const Duration timeLimit = Duration(seconds: 20);

  final LocationPlatform _platform;

  Future<LatLng> locate() async {
    try {
      if (!await _platform.isServiceEnabled()) {
        throw const LocationException(
          LocationFailure.serviceDisabled,
          'Turn on location and try again.',
        );
      }
      var permission = await _platform.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _platform.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        throw const LocationException(
          LocationFailure.deniedForever,
          "Location is blocked. Allow it in your phone's settings.",
        );
      }
      if (permission == LocationPermission.denied) {
        throw const LocationException(
          LocationFailure.denied,
          'Location permission was not given.',
        );
      }
      // An approximate reading is kilometres wide, so it could never pass the check below. Saying so
      // now also avoids waiting for a fix that may not arrive. Precise location is not requested again.
      if (await _isApproximateOnly()) {
        throw const LocationException(
          LocationFailure.reducedAccuracy,
          'Only your approximate location is allowed, which cannot tell whether we serve your '
          'address. Allow precise location in settings, or tap your place on the map.',
        );
      }
      final position = await _platform.currentPosition(_settings());
      if (position.accuracy > worstAccuracyMetres) {
        throw const LocationException(
          LocationFailure.inaccurate,
          'Your location is not exact enough. Allow precise location.',
        );
      }
      final at = LatLng(position.latitude, position.longitude);
      if (!at.isValid) throw const FormatException('invalid position');
      return at;
    } on LocationException {
      rethrow;
    } catch (_) {
      throw const LocationException(
        LocationFailure.unavailable,
        'Could not get your location. Try again.',
      );
    }
  }

  Future<bool> openSettings() => _platform.openAppSettings();

  // Where the platform cannot say, the reading's own accuracy still decides.
  Future<bool> _isApproximateOnly() async {
    try {
      return await _platform.accuracyStatus() == LocationAccuracyStatus.reduced;
    } catch (_) {
      return false;
    }
  }

  /// The phone's location (GPS) switch, for [LocationFailure.serviceDisabled]. iOS has no public way
  /// to it and opens the app's own settings instead.
  Future<bool> openLocationSettings() => _platform.openLocationSettings();

  // Android uses the phone's own location service: Google's would first ask the user to accept
  // its "Location Accuracy" terms and gives nothing to one who declines.
  static LocationSettings _settings() {
    const accuracy = LocationAccuracy.high;
    return defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            accuracy: accuracy,
            timeLimit: timeLimit,
            forceLocationManager: true,
          )
        : const LocationSettings(accuracy: accuracy, timeLimit: timeLimit);
  }
}
