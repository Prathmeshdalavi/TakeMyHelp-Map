import 'dart:ui' show Color;

import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Search radius rules shared with the backend: 3 km default, 5 km maximum.
const double defaultRadiusKm = 3;
const double maxRadiusKm = 5;

double clampRadiusKm(double km) => km.isNaN ? defaultRadiusKm : km.clamp(1, maxRadiusKm).toDouble();

/// Orange ring showing the helper search radius around [center].
Circle searchRadiusCircle(LatLng center, {double radiusKm = defaultRadiusKm}) {
  return Circle(
    circleId: const CircleId('search-radius'),
    center: center,
    radius: clampRadiusKm(radiusKm) * 1000,
    strokeColor: const Color(0x8CF58220),
    strokeWidth: 2,
    fillColor: const Color(0x12FF7900),
  );
}
