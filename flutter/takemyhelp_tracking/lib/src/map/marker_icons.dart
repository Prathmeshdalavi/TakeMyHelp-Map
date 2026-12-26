import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;

import '../theme/tracking_theme.dart';

/// The two markers, drawn so that they differ in shape as well as colour: the helper is a disc with
/// a direction arrow, home is a pin with a house.
class MarkerIcons {
  const MarkerIcons._(this.helper, this.helperStale, this.home);

  final gm.BitmapDescriptor helper;
  final gm.BitmapDescriptor helperStale;
  final gm.BitmapDescriptor home;

  static const Size helperSize = Size(44, 44);
  static const Size homeSize = Size(32, 42);

  static Future<MarkerIcons> draw(TrackingTheme theme, double ratio) async {
    Future<gm.BitmapDescriptor> icon(
      Size size,
      void Function(Canvas) paint,
    ) async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(ratio);
      paint(canvas);
      final picture = recorder.endRecording();
      final image = await picture.toImage(
        (size.width * ratio).ceil(),
        (size.height * ratio).ceil(),
      );
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      picture.dispose();
      image.dispose();
      return gm.BitmapDescriptor.bytes(
        bytes!.buffer.asUint8List(),
        width: size.width,
        height: size.height,
      );
    }

    return MarkerIcons._(
      await icon(helperSize, (c) => paintHelper(c, theme, theme.primary)),
      await icon(
        helperSize,
        (c) => paintHelper(c, theme, const Color(0xFFA0A0A0)),
      ),
      await icon(homeSize, (c) => paintHome(c, theme)),
    );
  }

  // Both shapes are the mock-up's, moved to start at the top left.
  static void paintHelper(Canvas canvas, TrackingTheme theme, Color fill) {
    const centre = Offset(22, 22);
    canvas.drawCircle(centre, 22, Paint()..color = theme.surface);
    canvas.drawCircle(centre, 18, Paint()..color = fill);
    // Points north; the map turns the marker to the direction of travel.
    canvas.drawPath(
      Path()
        ..moveTo(22, 12)
        ..lineTo(29, 29)
        ..lineTo(22, 25)
        ..lineTo(15, 29)
        ..close(),
      Paint()..color = theme.ink,
    );
  }

  static void paintHome(Canvas canvas, TrackingTheme theme) {
    canvas.drawPath(
      Path()
        ..moveTo(16, 42)
        ..cubicTo(10, 32, 1, 26, 1, 16)
        ..arcToPoint(const Offset(31, 16), radius: const Radius.circular(15))
        ..cubicTo(31, 26, 22, 32, 16, 42)
        ..close(),
      Paint()..color = theme.ink,
    );
    canvas.drawPath(
      Path()
        ..moveTo(9, 15)
        ..lineTo(16, 9)
        ..lineTo(23, 15)
        ..lineTo(23, 22)
        ..lineTo(9, 22)
        ..close(),
      Paint()..color = theme.surface,
    );
  }
}
