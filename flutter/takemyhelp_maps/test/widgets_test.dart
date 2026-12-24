import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:takemyhelp_maps/takemyhelp_maps.dart';

import 'fakes.dart';

void main() {
  group('TmhMapView', () {
    testWidgets('shows loading, then zoom buttons that move the camera', (
      tester,
    ) async {
      final surface = FakeSurface();
      await tester.pumpWidget(app(TmhMapView(surfaceBuilder: surface.build)));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      surface.ready();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.tap(find.byTooltip('Zoom out'));
      expect(surface.driver.updates, hasLength(2));
    });

    testWidgets('a map that never starts becomes an error with a retry', (
      tester,
    ) async {
      final surface = FakeSurface();
      final errors = <MapsApiException>[];
      await tester.pumpWidget(
        app(
          TmhMapView(
            surfaceBuilder: surface.build,
            loadTimeout: const Duration(seconds: 1),
            onError: errors.add,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('The map could not load'), findsOneWidget);
      expect(errors.single.code, 'MAP_LOAD_FAILED');
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      surface.ready();
      await tester.pump();
    });

    testWidgets('redraws markers when the controller changes, and lets go', (
      tester,
    ) async {
      final surface = FakeSurface();
      final markers = MarkerController();
      final camera = MapsCameraController();
      await tester.pumpWidget(
        app(
          TmhMapView(
            surfaceBuilder: surface.build,
            markers: markers,
            camera: camera,
          ),
        ),
      );
      surface.ready();
      markers.put(const MapsMarker(id: 'a', position: LatLng(19, 72)));
      await tester.pump();
      expect(surface.marker.markerId.value, 'a');
      expect(camera.isAttached, isTrue);

      await tester.pumpWidget(app(const SizedBox()));
      expect(camera.isAttached, isFalse);
      markers.put(const MapsMarker(id: 'b', position: LatLng(18, 72)));
    });
  });

  group('TmhLocationPicker', () {
    testWidgets('tap and drag report the point and show serviceability', (
      tester,
    ) async {
      final surface = FakeSurface();
      final host = FakeHost();
      final chosen = <LatLng>[];
      await tester.pumpWidget(
        app(
          TmhLocationPicker(
            host: host,
            onChanged: chosen.add,
            surfaceBuilder: surface.build,
          ),
        ),
      );
      surface.ready();
      surface.tap(const LatLng(19.1, 72.9));
      await tester.pump();
      await tester.pump();
      expect(find.text('19.10000, 72.90000'), findsOneWidget);
      expect(find.text('We serve this location'), findsOneWidget);
      expect(surface.marker.draggable, isTrue);

      surface.marker.onDragEnd!(surface.marker.position);
      expect(chosen, [const LatLng(19.1, 72.9)]);
      expect(host.calls.single.$1, '/zones/check');
    });

    testWidgets(
      'current location selects, moves the camera and reports address',
      (tester) async {
        final surface = FakeSurface();
        final chosen = <LatLng>[];
        final addresses = <String>[];
        await tester.pumpWidget(
          app(
            TmhLocationPicker(
              host: FakeHost(),
              onChanged: chosen.add,
              onAddress: addresses.add,
              addressResolver: (_) async => 'Bandra',
              locate: () async => const LatLng(19.05, 72.84),
              surfaceBuilder: surface.build,
            ),
          ),
        );
        surface.ready();
        await tester.tap(find.text('Use my current location'));
        await tester.pumpAndSettle();
        expect(chosen, [const LatLng(19.05, 72.84)]);
        expect(addresses, ['Bandra']);
        expect(find.text('Bandra'), findsOneWidget);
        expect(surface.driver.updates, hasLength(1));
      },
    );

    testWidgets('opens at the starting point without selecting it', (
      tester,
    ) async {
      final surface = FakeSurface();
      final chosen = <LatLng>[];
      await tester.pumpWidget(
        app(
          TmhLocationPicker(
            host: FakeHost(),
            onChanged: chosen.add,
            initialCenter: const LatLng(18.52, 73.85),
            surfaceBuilder: surface.build,
          ),
        ),
      );
      surface.ready();
      await tester.pump();
      expect(surface.config!.initialCenter, const LatLng(18.52, 73.85));
      expect(surface.config!.markers, isEmpty);
      expect(chosen, isEmpty);
    });

    testWidgets('a blocked permission offers the settings', (tester) async {
      var opened = false;
      await tester.pumpWidget(
        app(
          TmhLocationPicker(
            host: FakeHost(),
            onChanged: (_) {},
            locate: () async => throw const LocationException(
              LocationFailure.deniedForever,
              'Location is blocked.',
            ),
            onOpenSettings: () async => opened = true,
            surfaceBuilder: (_, _) => const SizedBox(),
            // A surface that never reports ready must not leave a timer behind.
          ),
        ),
      );
      await tester.tap(find.text('Use my current location'));
      await tester.pump();
      expect(find.text('Location is blocked.'), findsOneWidget);
      await tester.tap(find.text('Open settings'));
      expect(opened, isTrue);
      await tester.pumpWidget(app(const SizedBox()));
    });

    testWidgets('approximate permission explains itself and offers settings', (
      tester,
    ) async {
      var settings = 0;
      final chosen = <LatLng>[];
      final surface = FakeSurface();
      await tester.pumpWidget(
        app(
          TmhLocationPicker(
            host: FakeHost(),
            onChanged: chosen.add,
            locate: () async => throw const LocationException(
              LocationFailure.reducedAccuracy,
              'Only your approximate location is allowed.',
            ),
            onOpenSettings: () async => settings++,
            surfaceBuilder: surface.build,
          ),
        ),
      );
      surface.ready();
      await tester.tap(find.text('Use my current location'));
      await tester.pump();
      expect(
        find.text('Only your approximate location is allowed.'),
        findsOneWidget,
      );
      expect(find.text('Turn on location'), findsNothing);
      expect(settings, 0);
      await tester.tap(find.text('Open settings'));
      expect(settings, 1);
      // The map stays usable: a tap chooses the place and clears the message.
      surface.config!.onTap!(const LatLng(19.05, 72.84));
      await tester.pumpAndSettle();
      expect(chosen, [const LatLng(19.05, 72.84)]);
      expect(find.text('Open settings'), findsNothing);
      await tester.pumpWidget(app(const SizedBox()));
    });

    testWidgets('location turned off offers the switch, not app settings', (
      tester,
    ) async {
      var location = 0;
      var appSettings = 0;
      await tester.pumpWidget(
        app(
          TmhLocationPicker(
            host: FakeHost(),
            onChanged: (_) {},
            locate: () async => throw const LocationException(
              LocationFailure.serviceDisabled,
              'Turn on location and try again.',
            ),
            onOpenSettings: () async => appSettings++,
            onOpenLocationSettings: () async => location++,
            surfaceBuilder: (_, _) => const SizedBox(),
          ),
        ),
      );
      expect(find.text('Turn on location'), findsNothing);
      await tester.tap(find.text('Use my current location'));
      await tester.pump();
      expect(find.text('Open settings'), findsNothing);
      await tester.tap(find.text('Turn on location'));
      expect((location, appSettings), (1, 0));
      await tester.pumpWidget(app(const SizedBox()));
    });

    testWidgets('starts at the app value, and takes a new one after a reset', (
      tester,
    ) async {
      final surface = FakeSurface();
      final chosen = <LatLng>[];
      Widget picker(LatLng? value) => app(
        TmhLocationPicker(
          host: FakeHost(),
          onChanged: chosen.add,
          value: value,
          surfaceBuilder: surface.build,
        ),
      );
      const first = LatLng(19, 72);
      await tester.pumpWidget(picker(first));
      expect(surface.config!.initialCenter, first);

      // A new value before the native map exists still reaches the camera.
      await tester.pumpWidget(picker(const LatLng(18, 73)));
      await tester.pump();
      surface.ready();
      await tester.pump();
      expect(surface.driver.updates, hasLength(1));

      await tester.pumpWidget(picker(null));
      await tester.pumpAndSettle();
      await tester.pumpWidget(picker(first));
      await tester.pumpAndSettle();
      expect(surface.marker.position.latitude, first.latitude);
      expect(chosen, isEmpty);

      await tester.pumpWidget(picker(const LatLng(0, 0)));
      await tester.pumpAndSettle();
      expect(surface.config!.markers, isEmpty);
    });

    testWidgets('an invalid first value is ignored', (tester) async {
      final surface = FakeSurface();
      await tester.pumpWidget(
        app(
          TmhLocationPicker(
            host: FakeHost(),
            onChanged: (_) {},
            value: const LatLng(0, 0),
            surfaceBuilder: surface.build,
          ),
        ),
      );
      surface.ready();
      await tester.pump();
      expect(surface.config!.initialCenter, TmhMapView.defaultCenter);
      expect(surface.config!.markers, isEmpty);
    });

    testWidgets('clears the pin when the app resets its value', (tester) async {
      final surface = FakeSurface();
      Widget picker(LatLng? value) => app(
        TmhLocationPicker(
          host: FakeHost(),
          onChanged: (_) {},
          value: value,
          surfaceBuilder: surface.build,
        ),
      );
      await tester.pumpWidget(picker(const LatLng(19, 72)));
      surface.ready();
      await tester.pump();
      expect(surface.config!.markers, hasLength(1));
      await tester.pumpWidget(picker(null));
      await tester.pumpAndSettle();
      expect(surface.config!.markers, isEmpty);
      expect(
        find.text('Tap the map or use your current location.'),
        findsOneWidget,
      );
    });

    testWidgets('follows the app value without echoing it, and can be locked', (
      tester,
    ) async {
      final surface = FakeSurface();
      final chosen = <LatLng>[];
      Widget picker(LatLng value) => app(
        TmhLocationPicker(
          host: FakeHost(),
          onChanged: chosen.add,
          value: value,
          enabled: false,
          surfaceBuilder: surface.build,
        ),
      );
      await tester.pumpWidget(picker(const LatLng(19, 72)));
      surface.ready();
      await tester.pump();
      expect(surface.config!.onTap, isNull);
      expect(surface.marker.draggable, isFalse);

      await tester.pumpWidget(picker(const LatLng(18, 73)));
      await tester.pumpAndSettle();
      expect(find.text('18.00000, 73.00000'), findsOneWidget);
      expect(chosen, isEmpty);
      expect(surface.driver.updates, hasLength(1));
      final button = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('Use my current location'),
          matching: find.byWidgetPredicate((w) => w is FilledButton),
        ),
      );
      expect(button.onPressed, isNull);
    });
  });

  group('pending location requests', () {
    const gps = LatLng(19, 72);
    const tapped = LatLng(18, 73);

    Future<(FakeSurface, List<LatLng>, Completer<LatLng>)> start(
      WidgetTester tester, {
      Future<Object?> Function(LatLng)? answer,
    }) async {
      final surface = FakeSurface();
      final chosen = <LatLng>[];
      final reading = Completer<LatLng>();
      await tester.pumpWidget(
        app(_picker(surface, chosen, reading, answer: answer)),
      );
      surface.ready();
      await tester.tap(find.text('Use my current location'));
      await tester.pump();
      return (surface, chosen, reading);
    }

    testWidgets('a tap made while the server is slow stays the last report', (
      tester,
    ) async {
      final slow = Completer<Object?>();
      final (surface, chosen, reading) = await start(
        tester,
        answer: (at) =>
            at == gps ? slow.future : Future.value({'serviceable': true}),
      );
      reading.complete(gps);
      await tester.pump();
      // Reported at once, although the server has not answered.
      expect(chosen, [gps]);
      surface.tap(tapped);
      await tester.pump();
      slow.complete({'serviceable': false});
      await tester.pumpAndSettle();
      expect(chosen, [gps, tapped]);
      expect(surface.marker.position.latitude, tapped.latitude);
      expect(find.text('We serve this location'), findsOneWidget);
    });

    testWidgets('a reading that arrives after a tap is ignored', (
      tester,
    ) async {
      final (surface, chosen, reading) = await start(tester);
      surface.tap(tapped);
      await tester.pump();
      reading.complete(gps);
      await tester.pumpAndSettle();
      expect(chosen, [tapped]);
      expect(surface.marker.position.latitude, tapped.latitude);
      expect(surface.driver.updates, isEmpty);
    });

    for (final reEnable in [false, true]) {
      testWidgets(
        'disabling drops the reading${reEnable ? ', even once re-enabled' : ''}',
        (tester) async {
          final (surface, chosen, reading) = await start(tester);
          await tester.pumpWidget(
            app(_picker(surface, chosen, reading, enabled: false)),
          );
          if (reEnable) {
            await tester.pumpWidget(app(_picker(surface, chosen, reading)));
          }
          reading.complete(gps);
          await tester.pumpAndSettle();
          expect(chosen, isEmpty);
          expect(surface.config!.markers, isEmpty);
          expect(find.text('Finding you…'), findsNothing);
        },
      );
    }

    testWidgets('a new app value wins over a running reading', (tester) async {
      final (surface, chosen, reading) = await start(tester);
      await tester.pumpWidget(
        app(_picker(surface, chosen, reading, value: tapped)),
      );
      reading.complete(gps);
      await tester.pumpAndSettle();
      expect(chosen, isEmpty);
      expect(surface.marker.position.latitude, tapped.latitude);
    });
  });

  group('camera controller replacement', () {
    testWidgets('moves the live map to the new controller', (tester) async {
      final surface = FakeSurface();
      final a = MapsCameraController();
      final b = MapsCameraController();
      Widget view(MapsCameraController? camera) =>
          app(TmhMapView(camera: camera, surfaceBuilder: surface.build));
      await tester.pumpWidget(view(a));
      surface.ready();
      surface.config!.onCameraMoved(const LatLng(18, 73), 15);
      await tester.pumpWidget(view(b));
      expect(a.isAttached, isFalse);
      expect(b.isAttached, isTrue);
      expect(b.center, const LatLng(18, 73));

      await tester.tap(find.byTooltip('Zoom in'));
      await b.moveTo(const LatLng(19, 72));
      await a.zoomIn();
      expect(surface.driver.updates, hasLength(2));

      await tester.pumpWidget(view(null));
      expect(b.isAttached, isFalse);
      await tester.tap(find.byTooltip('Zoom out'));
      expect(surface.driver.updates, hasLength(3));
    });

    testWidgets('a controller given before the map is ready gets it', (
      tester,
    ) async {
      final surface = FakeSurface();
      final a = MapsCameraController();
      final b = MapsCameraController();
      await b.moveTo(const LatLng(18, 73));
      await tester.pumpWidget(
        app(TmhMapView(camera: a, surfaceBuilder: surface.build)),
      );
      await tester.pumpWidget(
        app(TmhMapView(camera: b, surfaceBuilder: surface.build)),
      );
      surface.ready();
      expect(a.isAttached, isFalse);
      expect(b.isAttached, isTrue);
      expect(surface.driver.updates, hasLength(1));
    });
  });
}

Widget _picker(
  FakeSurface surface,
  List<LatLng> chosen,
  Completer<LatLng> reading, {
  bool enabled = true,
  LatLng? value,
  Future<Object?> Function(LatLng)? answer,
}) => TmhLocationPicker(
  host: FakeHost(answer),
  locate: () => reading.future,
  onChanged: chosen.add,
  enabled: enabled,
  value: value,
  surfaceBuilder: surface.build,
);
