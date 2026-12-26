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

  static const Size helperSize = Size(48, 48);
  static const Size homeSize = Size(36, 46);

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

  static void paintHelper(Canvas canvas, TrackingTheme theme, Color fill) {
    const centre = Offset(24, 24);
    canvas.drawCircle(centre, 23, Paint()..color = theme.surface);
    canvas.drawCircle(centre, 19, Paint()..color = fill);
    // Points north; the map turns the marker to the direction of travel.
    canvas.drawPath(
      Path()
        ..moveTo(24, 13)
        ..lineTo(32, 32)
        ..lineTo(24, 28)
        ..lineTo(16, 32)
        ..close(),
      Paint()..color = theme.ink,
    );
  }

  static void paintHome(Canvas canvas, TrackingTheme theme) {
    canvas.drawPath(
      Path()
        ..moveTo(18, 46)
        ..cubicTo(12, 35, 1, 29, 1, 18)
        ..arcToPoint(const Offset(35, 18), radius: const Radius.circular(17))
        ..cubicTo(35, 29, 24, 35, 18, 46)
        ..close(),
      Paint()..color = theme.ink,
    );
    canvas.drawPath(
      Path()
        ..moveTo(9, 18)
        ..lineTo(18, 10)
        ..lineTo(27, 18)
        ..lineTo(24, 18)
        ..lineTo(24, 26)
        ..lineTo(12, 26)
        ..lineTo(12, 18)
        ..close(),
      Paint()..color = theme.surface,
    );
  }
}
