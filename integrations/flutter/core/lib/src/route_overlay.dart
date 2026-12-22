import 'dart:ui' show Color;

import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'polyline_codec.dart';

/// Builds the route lines: a white casing under a highlighted orange line.
class RouteOverlay {
  const RouteOverlay._();

  static const Color accent = Color(0xFFFF7900);

  /// [encoded] is a Routes API `encodedPolyline`. Throws [FormatException] if it is malformed.
  static Set<Polyline> fromEncoded(String encoded, {String id = 'route', bool selected = true}) {
    final points = decodePolyline(encoded);
    if (points.length < 2) return const {};
    return {
      if (selected)
        Polyline(polylineId: PolylineId('$id-casing'), points: points, width: 9, color: const Color(0xFFFFFFFF), zIndex: 1),
      Polyline(
        polylineId: PolylineId(id),
        points: points,
        width: 5,
        color: selected ? accent : const Color(0xFF9AA0A6),
        zIndex: selected ? 2 : 0,
      ),
    };
  }
}
