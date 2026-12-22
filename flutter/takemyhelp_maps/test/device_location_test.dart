import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:takemyhelp_maps/takemyhelp_maps.dart';

class FakePlatform extends LocationPlatform {
  FakePlatform({
    this.enabled = true,
    this.permission = LocationPermission.whileInUse,
    this.afterRequest = LocationPermission.whileInUse,
    this.latitude = 19,
    this.accuracy = 10,
    this.failure,
  });

  final bool enabled;
  final LocationPermission permission;
  final LocationPermission afterRequest;
  final double latitude;
  final double accuracy;
  final Object? failure;
  int requests = 0;
  LocationSettings? settings;

  @override
  Future<bool> isServiceEnabled() async => enabled;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return afterRequest;
  }

  @override
  Future<Position> currentPosition(LocationSettings value) async {
    settings = value;
    if (failure != null) throw failure!;
    return Position(
      latitude: latitude,
      longitude: 72,
      accuracy: accuracy,
      timestamp: DateTime(2026),
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

Matcher fails(LocationFailure failure) => throwsA(
  isA<LocationException>().having((e) => e.failure, 'failure', failure),
);

void main() {
  test(
    'returns the position, asking for permission only when undecided',
    () async {
      final granted = FakePlatform();
      expect(
        await DeviceLocationService(granted).locate(),
        const LatLng(19, 72),
      );
      expect(granted.requests, 0);

      final undecided = FakePlatform(permission: LocationPermission.denied);
      await DeviceLocationService(undecided).locate();
      expect(undecided.requests, 1);
    },
  );

  test('names each way of failing', () async {
    final cases = {
      LocationFailure.serviceDisabled: FakePlatform(enabled: false),
      LocationFailure.denied: FakePlatform(
        permission: LocationPermission.denied,
        afterRequest: LocationPermission.denied,
      ),
      LocationFailure.deniedForever: FakePlatform(
        permission: LocationPermission.deniedForever,
      ),
      LocationFailure.inaccurate: FakePlatform(accuracy: 2000),
      LocationFailure.unavailable: FakePlatform(failure: Exception('timeout')),
    };
    for (final MapEntry(:key, :value) in cases.entries) {
      await expectLater(DeviceLocationService(value).locate(), fails(key));
    }
    await expectLater(
      DeviceLocationService(FakePlatform(latitude: 200)).locate(),
      fails(LocationFailure.unavailable),
    );
  });

  test(
    'on Android uses the phone location service, with a time limit',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final platform = FakePlatform();
      await DeviceLocationService(platform).locate();
      final settings = platform.settings! as AndroidSettings;
      expect(settings.forceLocationManager, isTrue);
      expect(settings.timeLimit, DeviceLocationService.timeLimit);
      expect(settings.foregroundNotificationConfig, isNull);
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
