import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

import 'screen_support.dart';
import 'support.dart';

void main() {
  group('states', () {
    screenTest('loading, then failed with a retry', (s) async {
      await s.open();
      expect(find.bySemanticsLabel('Loading tracking'), findsOneWidget);
      await s.tester.pump(const Duration(seconds: 16));
      expect(find.text("Couldn't load tracking"), findsOneWidget);
      await s.tester.tap(find.text('Try again'));
      await s.tester.pump();
      expect(s.source.watches, 2);
    });

    screenTest('live shows arrival, distance and age', (s) async {
      await s.open();
      await s.moving();
      expect(find.text('Sample is on the way'), findsOneWidget);
      expect(find.text('8 min'), findsOneWidget);
      expect(find.text('1.4 km · Updated just now'), findsOneWidget);
      expect(s.map.data.helperStyle, HelperMarkerStyle.live);
      expect(s.map.data.route, isNotEmpty);
    });

    screenTest('stale says "about" and dims the route', (s) async {
      await s.open();
      await s.moving(age: const Duration(minutes: 2));
      expect(find.text('about 8 min'), findsOneWidget);
      expect(find.text('1.4 km · Last seen 2 min ago'), findsOneWidget);
      expect(s.map.data.routeDimmed, isTrue);
    });

    screenTest('helper offline has no arrival time or route', (s) async {
      await s.open();
      await s.moving(age: const Duration(minutes: 6));
      expect(find.text("We can't see Sample's location"), findsOneWidget);
      expect(
        find.text('Last seen 6 min ago. You can call Sample.'),
        findsOneWidget,
      );
      expect(find.textContaining('8 min'), findsNothing);
      expect(s.map.data.route, isEmpty);
      expect(s.map.data.helperStyle, HelperMarkerStyle.faded);
    });

    screenTest('network loss shows a banner over the last update', (s) async {
      await s.open();
      await s.moving();
      await s.send(null, TrackingConnection.offline);
      expect(
        find.text("You're offline. Showing the last update."),
        findsOneWidget,
      );
      expect(find.text('Sample was on the way'), findsOneWidget);
      await s.send(null, TrackingConnection.reconnecting);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    screenTest('offline before any data', (s) async {
      await s.open();
      await s.send(null, TrackingConnection.offline);
      expect(find.text("You're offline"), findsOneWidget);
    });

    screenTest('waiting shows home only', (s) async {
      await s.open();
      await s.send(snapshot(stage: TrackingStage.assigned));
      expect(find.text('Sample is assigned'), findsOneWidget);
      expect(s.map.data.helper, isNull);
      expect(s.map.data.home, home);
    });

    screenTest('no route means no arrival time', (s) async {
      await s.open();
      await s.send(snapshot(fix: fixAt(s.now)));
      expect(find.text('Arrival time unavailable'), findsOneWidget);
    });

    screenTest('arrived offers the booking', (s) async {
      await s.open();
      await s.moving(stage: TrackingStage.arrived);
      expect(find.text('Sample has arrived'), findsOneWidget);
      expect(s.map.data.route, isEmpty);
      await s.tester.tap(find.text('View booking ›'));
      expect(s.views, 1);
    });

    for (final (stage, title) in [
      (TrackingStage.completed, 'Visit completed'),
      (TrackingStage.cancelled, 'Booking cancelled'),
    ]) {
      screenTest('$title ends on a card with Back', (s) async {
        await s.open();
        await s.send(snapshot(stage: stage));
        expect(find.text(title), findsOneWidget);
        expect(find.byKey(const Key('fake-map')), findsNothing);
        await s.tester.tap(find.text('Back'));
        expect(s.backs, 1);
      });
    }

    screenTest('a failure after data keeps the sheet', (s) async {
      await s.open();
      await s.moving();
      s.source.fail();
      await s.tester.pump();
      expect(find.text('Tracking stopped updating'), findsOneWidget);
      expect(find.text('Sample'), findsOneWidget);
    });

    screenTest('a map that never loads can be reloaded', (s) async {
      s.map.ready = false;
      await s.open();
      await s.moving();
      await s.tester.pump(const Duration(seconds: 16));
      expect(find.text('The map could not load'), findsOneWidget);
      expect(find.text('Sample is on the way'), findsOneWidget);
      s.map.ready = true;
      await s.tester.tap(find.text('Reload map'));
      await s.tester.pump();
      await s.tester.pump();
      expect(find.text('The map could not load'), findsNothing);
      expect(s.map.builds, 2);
    });
  });

  group('camera', () {
    screenTest('movement alone does not move the camera', (s) async {
      await s.open();
      await s.moving();
      expect(s.map.moves, ['fit']);
      await s.send(
        snapshot(fix: fixAt(s.now, nearer), route: routeFrom(nearer)),
      );
      expect(s.map.data.helper, nearer);
      expect(s.map.moves, ['fit']);
    });

    screenTest('after a touch nothing moves it until Show route', (s) async {
      await s.open();
      await s.moving();
      expect(find.text('Show route'), findsNothing);
      await s.tester.dragFrom(const Offset(100, 400), const Offset(60, 40));
      await s.tester.pump();
      s.map.moves.clear();

      // New data, a new state, stale, arrival and a sheet drag.
      await s.send(
        snapshot(fix: fixAt(s.now, nearer), route: routeFrom(nearer)),
      );
      await s.tester.pump(const Duration(minutes: 2));
      await s.tester.tap(find.byKey(const Key('sheet-handle')));
      await s.tester.pumpAndSettle();
      await s.moving(stage: TrackingStage.arrived);
      expect(s.map.moves, isEmpty);

      await s.tester.tap(find.byKey(const Key('sheet-handle')));
      await s.tester.pumpAndSettle();
      await s.tester.tap(find.byKey(const Key('sheet-handle')));
      await s.tester.pumpAndSettle();
      await s.tester.tap(find.text('Show route'));
      await s.tester.pumpAndSettle();
      expect(s.map.moves, ['fit']);
      expect(find.text('Show route'), findsNothing);
    });

    screenTest('zoom buttons hand the camera to the customer', (s) async {
      await s.open();
      await s.moving();
      await s.tester.tap(find.byTooltip('Zoom in'));
      await s.tester.tap(find.byTooltip('Zoom out'));
      await s.tester.pump();
      expect(s.map.moves, ['fit', 'zoomIn', 'zoomOut']);
      expect(find.text('Show route'), findsOneWidget);
    });
  });

  group('my location', () {
    screenTest('is absent without a way to read it', (s) async {
      await s.open();
      await s.moving();
      expect(find.byTooltip('My location'), findsNothing);
    });

    screenTest('centres on the customer and shows the dot', (s) async {
      await s.open(locate: () async => nearer);
      await s.moving();
      expect(s.map.data.showMyLocation, isFalse);
      await s.tester.tap(find.byTooltip('My location'));
      await s.tester.pump();
      expect(s.map.data.showMyLocation, isTrue);
      expect(s.map.moves, ['fit', 'center']);
    });

    for (final (problem, button) in [
      (TrackingLocationProblem.denied, null),
      (TrackingLocationProblem.blocked, 'Open settings'),
      (TrackingLocationProblem.serviceOff, 'Turn on location'),
      (TrackingLocationProblem.unavailable, null),
    ]) {
      screenTest('${problem.name} is explained', (s) async {
        await s.open(
          locate: () => Future.error(TrackingLocationException(problem)),
        );
        await s.moving();
        await s.tester.tap(find.byTooltip('My location'));
        await s.tester.pumpAndSettle();
        expect(find.text('Show where you are'), findsOneWidget);
        expect(s.map.data.showMyLocation, isFalse);
        if (button != null) {
          await s.tester.tap(find.text(button));
          await s.tester.pumpAndSettle();
          expect(s.settings + s.switches, 1);
        } else {
          await s.tester.tap(find.text('Not now'));
          await s.tester.pumpAndSettle();
        }
        expect(find.text('Sample is on the way'), findsOneWidget);
      });
    }
  });

  group('helper sheet', () {
    screenTest('opens in steps and calls the app back', (s) async {
      await s.open();
      await s.moving();
      expect(find.text('Get help').hitTestable(), findsNothing);
      await s.tester.tap(find.text('Call'));
      expect(s.calls, 1);
      await s.tester.tap(find.byKey(const Key('sheet-handle')));
      await s.tester.pumpAndSettle();
      expect(find.text('On the way'), findsOneWidget);
      await s.tester.tap(find.byKey(const Key('sheet-handle')));
      await s.tester.pumpAndSettle();
      await s.tester.tap(find.text('Get help'));
      expect(s.helps, 1);
    });

    screenTest('can be dragged up', (s) async {
      await s.open();
      await s.moving();
      final before = s.tester.getTopLeft(find.text('Sample')).dy;
      await s.tester.drag(find.text('Sample'), const Offset(0, -300));
      await s.tester.pumpAndSettle();
      expect(
        s.tester.getTopLeft(find.text('Sample')).dy,
        lessThan(before - 200),
      );
    });

    screenTest('has no Call without a callback', (s) async {
      await s.open(canCall: false);
      await s.moving();
      expect(find.text('Call'), findsNothing);
    });
  });

  group('layouts have no overflow', () {
    for (final size in const [
      Size(360, 640),
      Size(360, 800),
      Size(390, 844),
      Size(412, 915),
      Size(430, 932),
      Size(844, 390),
    ]) {
      for (final scale in [1.0, 2.0]) {
        screenTest('${size.width}x${size.height} at text $scale', (s) async {
          await s.open(
            size: size,
            textScale: scale,
            locate: () async => nearer,
          );
          await s.moving();
          await s.send(null, TrackingConnection.reconnecting);
          await s.moving(age: const Duration(minutes: 6));
          await s.tester.tap(find.byKey(const Key('sheet-handle')));
          await s.tester.pumpAndSettle();
          await s.moving(stage: TrackingStage.arrived);
          expect(s.tester.takeException(), isNull);
        });
      }
    }
  });
}
