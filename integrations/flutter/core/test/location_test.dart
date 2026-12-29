import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_maps_core/takemyhelp_maps_core.dart';

class FakeGateway implements LocationGateway {
  FakeGateway({this.check = LocationPermissionState.granted, this.request = LocationPermissionState.granted, this.fix, this.error});
  LocationPermissionState check;
  LocationPermissionState request;
  GeoFix? fix;
  Object? error;
  int requests = 0;

  @override
  Future<LocationPermissionState> checkPermission() async => check;
  @override
  Future<LocationPermissionState> requestPermission() async {
    requests++;
    return request;
  }

  @override
  Future<GeoFix> currentPosition({Duration timeout = const Duration(seconds: 12)}) async {
    if (error != null) throw error!;
    return fix!;
  }

  @override
  Stream<GeoFix> positionStream({int distanceFilterMeters = 20, ForegroundNotice? foreground}) => const Stream.empty();
  @override
  Future<bool> openAppSettings() async => true;
}

GeoFix fix(double lat, double lng, [DateTime? t]) =>
    GeoFix(lat: lat, lng: lng, accuracy: 5, timestamp: t ?? DateTime(2026, 1, 1));

void main() {
  group('LocationService', () {
    test('returns a validated fix', () async {
      final s = LocationService(FakeGateway(fix: fix(19, 72)));
      expect((await s.locate()).lat, 19);
    });

    test('asks once when permission was not decided, then succeeds', () async {
      final g = FakeGateway(check: LocationPermissionState.denied, fix: fix(19, 72));
      await LocationService(g).locate();
      expect(g.requests, 1);
    });

    test('maps denial, permanent denial and disabled services', () async {
      Future<LocationFailure> failure(LocationGateway g) async {
        try {
          await LocationService(g).locate();
        } on LocationException catch (e) {
          return e.failure;
        }
        fail('expected an exception');
      }

      expect(await failure(FakeGateway(check: LocationPermissionState.denied, request: LocationPermissionState.denied)),
          LocationFailure.permissionDenied);
      expect(await failure(FakeGateway(check: LocationPermissionState.deniedForever)), LocationFailure.permissionDeniedForever);
      expect(await failure(FakeGateway(check: LocationPermissionState.serviceDisabled)), LocationFailure.serviceDisabled);
    });

    test('maps timeouts, plugin errors and impossible coordinates', () async {
      Future<LocationFailure> failure(LocationGateway g) async {
        try {
          await LocationService(g).locate();
        } on LocationException catch (e) {
          return e.failure;
        }
        fail('expected an exception');
      }

      expect(await failure(FakeGateway(error: TimeoutException('x'))), LocationFailure.timeout);
      expect(await failure(FakeGateway(error: StateError('x'))), LocationFailure.unavailable);
      expect(await failure(FakeGateway(fix: fix(200, 0))), LocationFailure.invalid);
    });
  });

  group('LocationThrottle', () {
    final t0 = DateTime(2026, 1, 1, 12);

    test('publishes the first fix', () => expect(LocationThrottle().shouldPublish(fix(19, 72, t0)), isTrue));

    test('skips tiny moves inside the interval and publishes big moves', () {
      final th = LocationThrottle()..markPublished(fix(19, 72, t0));
      expect(th.shouldPublish(fix(19.00001, 72, t0.add(const Duration(seconds: 3)))), isFalse); // ~1 m
      expect(th.shouldPublish(fix(19.001, 72, t0.add(const Duration(seconds: 3)))), isTrue); // ~111 m
    });

    test('publishes after the interval even when stationary; active is faster than idle', () {
      final idle = LocationThrottle()..markPublished(fix(19, 72, t0));
      expect(idle.shouldPublish(fix(19, 72, t0.add(const Duration(seconds: 10)))), isFalse);
      expect(idle.shouldPublish(fix(19, 72, t0.add(const Duration(seconds: 31)))), isTrue);
      final active = LocationThrottle()
        ..active = true
        ..markPublished(fix(19, 72, t0));
      expect(active.shouldPublish(fix(19, 72, t0.add(const Duration(seconds: 6)))), isTrue);
    });

    test('distanceMeters is accurate', () {
      expect(distanceMeters(0, 0, 0, 0), 0);
      expect(distanceMeters(19.076, 72.8777, 18.5204, 73.8567) / 1000, inInclusiveRange(115, 125));
    });
  });
}
