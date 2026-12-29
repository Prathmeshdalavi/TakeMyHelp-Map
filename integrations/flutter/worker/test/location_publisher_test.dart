import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_maps_worker/takemyhelp_maps_worker.dart';

class StreamGateway implements LocationGateway {
  StreamGateway({this.permission = LocationPermissionState.granted});
  final LocationPermissionState permission;
  final controller = StreamController<GeoFix>();

  @override
  Future<LocationPermissionState> checkPermission() async => permission;
  @override
  Future<LocationPermissionState> requestPermission() async => permission;
  @override
  Future<GeoFix> currentPosition({Duration timeout = const Duration(seconds: 12)}) => throw UnimplementedError();
  @override
  Stream<GeoFix> positionStream({int distanceFilterMeters = 20, ForegroundNotice? foreground}) => controller.stream;
  @override
  Future<bool> openAppSettings() async => true;
}

GeoFix fix(double lat, double lng, int seconds) =>
    GeoFix(lat: lat, lng: lng, accuracy: 5, timestamp: DateTime(2026, 1, 1, 12).add(Duration(seconds: seconds)));

void main() {
  test('publishes only fixes that pass the throttle and ignores invalid coordinates', () async {
    final gateway = StreamGateway();
    final sent = <GeoFix>[];
    final pub = WorkerLocationPublisher(publish: (f) async => sent.add(f), location: LocationService(gateway));

    await pub.start();
    gateway.controller
      ..add(fix(19, 72, 0)) // first: published
      ..add(fix(19.00001, 72, 2)) // ~1 m, 2 s: skipped
      ..add(fix(300, 72, 4)) // invalid: skipped
      ..add(fix(19.002, 72, 6)); // ~222 m: published
    await Future<void>.delayed(Duration.zero);
    expect(sent.map((f) => f.lat), [19, 19.002]);
    await pub.stop();
    expect(pub.isRunning, isFalse);
  });

  test('does not start without permission', () async {
    final pub = WorkerLocationPublisher(
      publish: (_) async {},
      location: LocationService(StreamGateway(permission: LocationPermissionState.deniedForever)),
    );
    await expectLater(pub.start(), throwsA(isA<LocationException>()));
    expect(pub.isRunning, isFalse);
  });

  test('a failed publish is reported and retried on the next fix', () async {
    final gateway = StreamGateway();
    var calls = 0;
    final errors = <Object>[];
    final pub = WorkerLocationPublisher(
      publish: (_) async {
        if (++calls == 1) throw StateError('offline');
      },
      location: LocationService(gateway),
      onError: errors.add,
    );
    await pub.start();
    gateway.controller
      ..add(fix(19, 72, 0))
      ..add(fix(19, 72, 1));
    await Future<void>.delayed(Duration.zero);
    expect(errors, hasLength(1));
    expect(calls, 2);
    await pub.stop();
  });
}
