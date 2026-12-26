import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_tracking/src/map/marker_motion.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

import 'screen_support.dart';
import 'support.dart';

// An L-shaped road: north, then east.
const _a = LatLng(19.0700, 72.8700);
const _corner = LatLng(19.0710, 72.8700);
const _b = LatLng(19.0710, 72.8710);
const _road = [_a, _corner, _b];

HelperFix _fix(LatLng at, int seconds, [double? heading]) => HelperFix(
  position: at,
  recordedAt: start.add(Duration(seconds: seconds)),
  headingDegrees: heading,
);

Duration _aim(MarkerMotion m, HelperFix fix, {bool glide = true}) =>
    m.aim(fix, _road, glide: glide, staleAfter: const Duration(seconds: 60));

void main() {
  group('marker motion', () {
    test('the first position appears at once', () {
      final motion = MarkerMotion();
      expect(_aim(motion, _fix(_a, 0)), Duration.zero);
      expect(motion.pose!.position, _a);
    });

    test('glides round the corner, turning with the road', () {
      final motion = MarkerMotion();
      _aim(motion, _fix(_a, 0, 0));
      expect(_aim(motion, _fix(_b, 3)), const Duration(seconds: 3));
      expect(motion.pose!.position, _a);
      motion.advance(0.25);
      expect(motion.pose!.position.longitude, _a.longitude);
      expect(motion.pose!.heading, closeTo(0, 0.1));
      motion.advance(0.75);
      expect(motion.pose!.position.latitude, closeTo(_corner.latitude, 1e-9));
      expect(motion.pose!.heading, closeTo(90, 0.1));
      motion.advance(1);
      expect(motion.pose!.position, _b);
      expect(motion.pose!.ahead, isEmpty);
    });

    test('the drawn route starts at the marker', () {
      final motion = MarkerMotion();
      _aim(motion, _fix(_a, 0));
      _aim(motion, _fix(_b, 3));
      motion.advance(0.25);
      final drawn = motion.pose!.joinedTo([_b, home]);
      expect(drawn, [motion.pose!.position, _corner, _b, home]);
    });

    test('the glide lasts between half a second and five', () {
      final motion = MarkerMotion();
      _aim(motion, _fix(_a, 0));
      expect(_aim(motion, _fix(_corner, 30)), const Duration(seconds: 5));
      motion.advance(1);
      expect(_aim(motion, _fix(_b, 30)), const Duration(milliseconds: 500));
    });

    test('silence, a leap or reduced motion move it at once', () {
      for (final (next, glide) in [
        (_fix(_b, 61), true),
        (_fix(const LatLng(19.09, 72.87), 3), true),
        (_fix(_b, 3), false),
      ]) {
        final motion = MarkerMotion();
        _aim(motion, _fix(_a, 0));
        expect(_aim(motion, next, glide: glide), Duration.zero);
        expect(motion.pose!.position, next.position);
      }
    });

    test('the arrow keeps its direction for a step under 5 m', () {
      final motion = MarkerMotion();
      _aim(motion, _fix(_a, 0, 45));
      _aim(motion, _fix(const LatLng(19.07001, 72.87), 3, 200));
      expect(motion.pose!.heading, 45);
    });

    test('turns the short way round', () {
      expect(turn(350, 10, 0.5), closeTo(0, 1e-9));
      expect(turn(10, 350, 0.5), closeTo(0, 1e-9));
    });
  });

  // About 110 m on the way from `away` to `home`, and recorded three seconds later.
  const step = LatLng(19.0706, 72.8699);

  Future<void> report(Screen s, LatLng at) =>
      s.send(snapshot(fix: fixAt(s.now, at), route: routeFrom(at)));

  group('on screen', () {
    screenTest('the marker glides between reports', (s) async {
      await s.open();
      await report(s, away);
      await s.tester.pump(const Duration(seconds: 3));
      await report(s, step);
      expect(s.map.data.helper, away);
      await s.tester.pump(const Duration(milliseconds: 1500));
      final half = s.map.data.helper!;
      expect(half.latitude, inExclusiveRange(away.latitude, step.latitude));
      expect(s.map.data.route.first, half);
      await s.tester.pumpAndSettle();
      expect(s.map.data.helper, step);
    });

    screenTest('reduced motion moves it at once', (s) async {
      await s.open(reduceMotion: true);
      await report(s, away);
      await s.tester.pump(const Duration(seconds: 3));
      await report(s, step);
      expect(s.map.data.helper, step);
    });

    screenTest('the map is redrawn at most about 30 times a second', (s) async {
      await s.open();
      await report(s, away);
      await s.tester.pump(const Duration(seconds: 1));
      await report(s, step);
      var changes = 0;
      var last = s.map.data.helper;
      for (var i = 0; i < 60; i++) {
        await s.tester.pump(const Duration(milliseconds: 16));
        if (s.map.data.helper != last) changes++;
        last = s.map.data.helper;
      }
      expect(changes, inInclusiveRange(15, 31));
    });
  });

  group('following camera', () {
    screenTest('stays put while everything is in view', (s) async {
      await s.open();
      await report(s, away);
      await s.tester.pump(const Duration(seconds: 6));
      await report(s, step);
      expect(s.map.moves, ['fit']);
    });

    screenTest('refits when the helper leaves what was framed', (s) async {
      await s.open();
      await report(s, away);
      await s.tester.pump(const Duration(seconds: 6));
      await report(s, const LatLng(19.067, 72.866));
      expect(s.map.moves, ['fit', 'fit']);
    });

    screenTest('waits five seconds between refits, then catches up', (s) async {
      await s.open();
      await report(s, away);
      await s.tester.pump(const Duration(seconds: 2));
      await report(s, const LatLng(19.067, 72.866));
      expect(s.map.moves, ['fit']);
      await s.tester.pump(const Duration(seconds: 4));
      expect(s.map.moves, ['fit', 'fit']);
    });

    screenTest('tightens once the helper is much closer', (s) async {
      await s.open();
      await report(s, away);
      await s.tester.pump(const Duration(seconds: 6));
      await report(s, const LatLng(19.0755, 72.877));
      expect(s.map.moves, ['fit', 'fit']);
    });

    screenTest('a free camera ignores all of it', (s) async {
      await s.open();
      await report(s, away);
      await s.tester.tap(find.byTooltip('Zoom in'));
      s.map.moves.clear();
      for (final at in const [
        LatLng(19.067, 72.866),
        LatLng(19.0755, 72.877),
        LatLng(19.05, 72.85),
      ]) {
        await s.tester.pump(const Duration(seconds: 6));
        await report(s, at);
      }
      await s.tester.pumpAndSettle();
      expect(s.map.moves, isEmpty);
    });

    screenTest('a touch cancels a refit that was waiting', (s) async {
      await s.open();
      await report(s, away);
      await s.tester.pump(const Duration(seconds: 2));
      await report(s, const LatLng(19.067, 72.866));
      await s.tester.tap(find.byTooltip('Zoom out'));
      await s.tester.pump(const Duration(seconds: 10));
      expect(s.map.moves, ['fit', 'zoomOut']);
    });
  });
}
