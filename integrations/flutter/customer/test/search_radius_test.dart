import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:takemyhelp_maps_customer/takemyhelp_maps_customer.dart';

void main() {
  test('radius is clamped to 1..5 km and NaN falls back to the default', () {
    expect(clampRadiusKm(3), 3);
    expect(clampRadiusKm(9), 5);
    expect(clampRadiusKm(0), 1);
    expect(clampRadiusKm(double.nan), defaultRadiusKm);
  });

  test('searchRadiusCircle uses metres and the requested centre', () {
    final c = searchRadiusCircle(const LatLng(19, 72), radiusKm: 4);
    expect(c.radius, 4000);
    expect(c.center, const LatLng(19, 72));
  });
}
