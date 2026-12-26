import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:takemyhelp_tracking/src/ui/status_card.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

import 'screen_support.dart';
import 'support.dart';

/// A screen on its side, with the system bars such a phone has.
typedef _Case = ({Size size, EdgeInsets insets});

const _cases = <_Case>[
  (size: Size(568, 320), insets: EdgeInsets.fromLTRB(0, 24, 0, 0)),
  (size: Size(640, 360), insets: EdgeInsets.fromLTRB(0, 24, 48, 0)),
  // The moto g06 as tested, then the same phone turned the other way.
  (size: Size(937, 411), insets: EdgeInsets.fromLTRB(0, 24, 48, 0)),
  (size: Size(937, 411), insets: EdgeInsets.fromLTRB(48, 24, 0, 0)),
  (size: Size(932, 430), insets: EdgeInsets.fromLTRB(47, 0, 47, 21)),
  (size: Size(1280, 800), insets: EdgeInsets.fromLTRB(0, 24, 0, 24)),
];

Rect _of(Screen s, Finder finder) => s.tester.getRect(finder);

/// The part of the screen the card may use; it scrolls inside this when the text is large.
Rect _card(Screen s) => _of(
  s,
  find
      .ancestor(
        of: find.byType(StatusCard),
        matching: find.byType(SingleChildScrollView),
      )
      .first,
);

Rect _sheet(Screen s) => _of(
  s,
  find
      .ancestor(
        of: find.byKey(const Key('sheet-handle')),
        matching: find.byType(Material),
      )
      .first,
);

Future<void> _step(Screen s) async {
  await s.tester.tap(find.byKey(const Key('sheet-handle')));
  await s.tester.pumpAndSettle();
  await s.tester.pump(const Duration(milliseconds: 250));
  await s.tester.pumpAndSettle();
}

Future<void> _open(Screen s, _Case c, {double textScale = 1}) async {
  await s.open(
    size: c.size,
    insets: c.insets,
    textScale: textScale,
    locate: () async => nearer,
  );
  await s.moving();
  await s.tester.pumpAndSettle();
}

void main() {
  group('landscape', () {
    for (final c in _cases) {
      for (final scale in [1.0, 1.3, 2.0]) {
        screenTest('${c.size} ${c.insets} text $scale keeps the map clear', (
          s,
        ) async {
          await _open(s, c, textScale: scale);
          final safe = c.insets.deflateRect(Offset.zero & c.size);
          final padding = s.map.data.padding;
          final map = padding.deflateRect(Offset.zero & c.size);

          // The card and the sheet are beside the map, not on it.
          expect(_card(s).right, lessThanOrEqualTo(map.left));
          expect(_sheet(s).right, lessThanOrEqualTo(map.left));
          expect(_card(s).left, greaterThanOrEqualTo(safe.left));
          expect(_card(s).bottom, lessThanOrEqualTo(_sheet(s).top));
          expect(padding.bottom, c.insets.bottom);
          expect(map.width, greaterThan(c.size.width * 0.38));
          expect(map.height, greaterThan(c.size.height * 0.6));

          // Every control is on the screen, clear of the system bars and of each other.
          final controls = [
            for (final label in [
              'Back',
              'Help',
              'Zoom in',
              'Zoom out',
              'My location',
            ])
              _of(s, find.byTooltip(label)),
          ];
          for (final (i, rect) in controls.indexed) {
            expect(safe.intersect(rect), rect);
            expect(rect.overlaps(_card(s)), isFalse);
            expect(rect.overlaps(_sheet(s)), isFalse);
            for (final other in controls.skip(i + 1)) {
              expect(rect.overlaps(other), isFalse);
            }
          }
          expect(s.tester.takeException(), isNull);
        });
      }
    }

    // Whether the lines then fit depends on the font, so that is checked on a phone.
    screenTest('large text gets a wider panel', (s) async {
      await _open(s, _cases[2]);
      final usual = s.map.data.padding.left;
      await s.close();
      await _open(s, _cases[2], textScale: 2);
      expect(s.map.data.padding.left, greaterThan(usual));
    });

    screenTest('the sheet opens in its panel and leaves the map alone', (
      s,
    ) async {
      await _open(s, _cases[2]);
      final collapsed = _sheet(s);
      final padding = s.map.data.padding;
      s.map.moves.clear();

      await _step(s);
      expect(find.text('On the way').hitTestable(), findsOneWidget);
      await _step(s);
      await s.tester.tap(find.text('Get help'));
      expect(s.helps, 1);
      expect(_sheet(s).top, lessThan(collapsed.top));
      expect(_sheet(s).right, collapsed.right);
      expect(s.map.data.padding, padding);
      expect(s.map.moves, isEmpty);
      await s.tester.tap(find.byTooltip('Back'));
      expect(s.backs, 1);
    });

    screenTest('the map can be moved, zoomed and followed again', (s) async {
      await _open(s, _cases[0]);
      s.map.moves.clear();
      await s.tester.tap(find.byTooltip('Zoom in'));
      await s.tester.tap(find.byTooltip('Zoom out'));
      expect(s.map.moves, containsAllInOrder(['zoomIn', 'zoomOut']));

      await s.tester.drag(
        find.byKey(const Key('fake-map')),
        const Offset(-40, 0),
        warnIfMissed: false,
      );
      await s.tester.pumpAndSettle();
      final route = _of(s, find.text('Show route'));
      expect(route.left, greaterThanOrEqualTo(s.map.data.padding.left));
      s.map.moves.clear();
      await s.tester.tap(find.text('Show route'));
      await s.tester.pumpAndSettle();
      expect(s.map.moves, ['fit']);
      await s.tester.tap(find.text('Call'));
      expect(s.calls, 1);
    });

    screenTest('the offline banner is over the map, not the card', (s) async {
      await _open(s, _cases[0], textScale: 2);
      await s.send(
        snapshot(fix: fixAt(s.now), route: routeFrom(away)),
        TrackingConnection.offline,
      );
      await s.tester.pumpAndSettle();
      final banner = _of(s, find.textContaining("You're offline"));
      expect(banner.overlaps(_card(s)), isFalse);
      expect(banner.overlaps(_of(s, find.byTooltip('Help'))), isFalse);
      expect(banner.left, greaterThanOrEqualTo(s.map.data.padding.left));
      expect(s.tester.takeException(), isNull);
    });

    screenTest('turning the phone and back keeps the screen working', (
      s,
    ) async {
      await s.open();
      await s.moving();
      await s.tester.pumpAndSettle();
      final portrait = s.map.data.padding;
      final sheet = _sheet(s);
      await _step(s);

      s.tester.view.physicalSize = const Size(844, 390);
      await s.tester.pumpAndSettle();
      expect(s.map.data.padding.left, greaterThan(0));
      expect(s.tester.takeException(), isNull);

      s.tester.view.physicalSize = const Size(390, 844);
      await s.tester.pumpAndSettle();
      expect(s.map.data.padding.left, portrait.left);
      expect(_sheet(s).width, sheet.width);
      await s.tester.tap(find.text('Call'));
      expect(s.calls, 1);
      expect(s.tester.takeException(), isNull);
    });
  });
}
