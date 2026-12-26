import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:takemyhelp_tracking/src/map/marker_motion.dart';
import 'package:takemyhelp_tracking/src/ui/motion.dart';
import 'package:takemyhelp_tracking/src/ui/status_card.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

import 'screen_support.dart';
import 'support.dart';

/// The top edge of the helper sheet.
double _sheetTop(Screen s) => s.tester
    .getTopLeft(
      find
          .ancestor(
            of: find.byKey(const Key('sheet-handle')),
            matching: find.byType(Material),
          )
          .first,
    )
    .dy;

Future<void> _step(Screen s) async {
  await s.tester.tap(find.byKey(const Key('sheet-handle')));
  await s.tester.pumpAndSettle();
}

void main() {
  group('helper sheet heights', () {
    screenTest('collapsed is 88, as in the mock-up', (s) async {
      await s.open(size: const Size(288, 608));
      await s.moving();
      await s.tester.pumpAndSettle();
      expect(_sheetTop(s), 520);
    });

    screenTest('the handle and Call keep a 48 target', (s) async {
      await s.open();
      await s.moving();
      await s.tester.pumpAndSettle();
      final handle = s.tester.getSize(find.byKey(const Key('sheet-handle')));
      expect(handle.height, 48);
      final call = find.ancestor(
        of: find.text('Call'),
        matching: find.byType(InkWell),
      );
      expect(s.tester.getSize(call.first).height, greaterThanOrEqualTo(48));
    });

    for (final size in const [Size(288, 608), Size(390, 844), Size(430, 932)]) {
      screenTest('"Get help" waits for the expanded sheet at $size', (s) async {
        await s.open(size: size);
        await s.moving();
        await _step(s);
        expect(find.text('On the way').hitTestable(), findsOneWidget);
        expect(find.text('Get help').hitTestable(), findsNothing);
        await _step(s);
        await s.tester.tap(find.text('Get help'));
        expect(s.helps, 1);
      });
    }
  });

  group('transitions', () {
    screenTest('one card fades into the next, which alone can be tapped', (
      s,
    ) async {
      await s.open();
      await s.moving();
      await s.tester.pumpAndSettle();
      await s.moving(stage: TrackingStage.arrived);
      await s.tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(StatusCard), findsNWidgets(2));
      expect(find.text('8 min').hitTestable(), findsNothing);
      await s.tester.pumpAndSettle();
      expect(find.byType(StatusCard), findsOneWidget);
    });

    screenTest('new numbers change in place', (s) async {
      await s.open();
      await s.moving();
      await s.tester.pumpAndSettle();
      await s.send(
        snapshot(
          fix: fixAt(s.now),
          route: routeFrom(away, time: const Duration(minutes: 7)),
        ),
      );
      expect(find.text('8 min'), findsNothing);
      expect(find.byType(StatusCard), findsOneWidget);
    });

    screenTest('with reduced motion nothing fades', (s) async {
      await s.open(reduceMotion: true);
      await s.moving();
      await s.moving(stage: TrackingStage.arrived);
      await s.tester.pump();
      expect(find.byType(StatusCard), findsOneWidget);
      expect(s.tester.binding.hasScheduledFrame, isFalse);
    });

    screenTest('the helper marker fades when the helper drops out', (s) async {
      await s.open();
      await s.moving();
      await s.tester.pumpAndSettle();
      expect(s.map.data.helperOpacity, 1);
      await s.send(snapshot(fix: fixAt(s.now), sharing: false));
      await s.tester.pump(const Duration(milliseconds: 100));
      expect(s.map.data.helperOpacity, inExclusiveRange(0.4, 1));
      await s.tester.pumpAndSettle();
      expect(s.map.data.helperOpacity, 0.4);
    });

    screenTest('a button shrinks while pressed', (s) async {
      await s.open();
      await s.moving();
      await s.tester.pumpAndSettle();
      double scale() => s.tester
          .widget<AnimatedScale>(
            find.ancestor(
              of: find.text('Call'),
              matching: find.byType(AnimatedScale),
            ),
          )
          .scale;
      final finger = await s.tester.startGesture(
        s.tester.getCenter(find.text('Call')),
      );
      await s.tester.pump();
      expect(scale(), lessThan(1));
      await finger.up();
      await s.tester.pumpAndSettle();
      expect(scale(), 1);
    });
  });

  group('loading shimmer', () {
    screenTest('runs while loading and stops once data arrives', (s) async {
      await s.open();
      await s.tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(Shimmer), findsNWidgets(2));
      expect(s.tester.binding.hasScheduledFrame, isTrue);
      await s.moving();
      await s.tester.pumpAndSettle();
      expect(find.byType(Shimmer), findsNothing);
      expect(s.tester.binding.hasScheduledFrame, isFalse);
    });

    screenTest('bars line up on the left, as in the mock-up', (s) async {
      await s.open(size: const Size(288, 608), reduceMotion: true);
      await s.tester.pump();
      final bars = find.byWidgetPredicate(
        (w) => '${w.runtimeType}' == 'Placeholder',
      );
      final left = [
        for (var i = 0; i < 4; i++) s.tester.getTopLeft(bars.at(i)).dx,
      ];
      expect(left, [28, 28, 16, 16]);
    });

    screenTest('stands still with reduced motion', (s) async {
      await s.open(reduceMotion: true);
      await s.tester.pump();
      expect(find.byType(Shimmer), findsNWidgets(2));
      expect(s.tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('marker polish', () {
    const a = LatLng(19.0700, 72.8700);
    const corner = LatLng(19.0710, 72.8700);
    const b = LatLng(19.0710, 72.8710);
    HelperFix fix(LatLng at, int seconds) => HelperFix(
      position: at,
      recordedAt: start.add(Duration(seconds: seconds)),
      headingDegrees: seconds == 0 ? 0 : null,
    );

    test('the arrow turns gradually after a corner', () {
      final motion = MarkerMotion();
      for (final next in [fix(a, 0), fix(b, 3)]) {
        motion.aim(
          next,
          const [a, corner, b],
          glide: true,
          staleAfter: const Duration(seconds: 60),
        );
      }
      // The road north is about 111 m of 216: this is a few metres round the corner.
      motion.advance(0.55);
      expect(motion.pose!.heading, inExclusiveRange(5, 85));
      motion.advance(0.7);
      expect(motion.pose!.heading, closeTo(90, 0.1));
    });

    screenTest('a repeated report does not cut the glide short', (s) async {
      await s.open();
      const step = LatLng(19.0706, 72.8699);
      await s.send(snapshot(fix: fixAt(s.now), route: routeFrom(away)));
      await s.tester.pump(const Duration(seconds: 3));
      final next = s.now;
      await s.send(snapshot(fix: fixAt(next, step), route: routeFrom(step)));
      await s.tester.pump(const Duration(seconds: 1));
      await s.send(snapshot(fix: fixAt(next, step), route: routeFrom(step)));
      await s.tester.pump(const Duration(seconds: 1));
      expect(s.map.data.helper, isNot(step));
      await s.tester.pumpAndSettle();
      expect(s.map.data.helper, step);
    });
  });
}
