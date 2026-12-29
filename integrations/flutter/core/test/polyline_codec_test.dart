import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_maps_core/takemyhelp_maps_core.dart';

void main() {
  test("decodes Google's reference polyline", () {
    final pts = decodePolyline('_p~iF~ps|U_ulLnnqC_mqNvxq`@');
    expect(pts, hasLength(3));
    expect(pts.first.latitude, 38.5);
    expect(pts.first.longitude, -120.2);
    expect(pts.last.latitude, 43.252);
    expect(pts.last.longitude, -126.453);
  });

  test('empty input yields no points and truncated input throws', () {
    expect(decodePolyline(''), isEmpty);
    expect(() => decodePolyline('_p~iF~ps|U_ulL'), throwsFormatException);
  });

  test('coordinate validation', () {
    expect(isValidCoordinate(19, 72), isTrue);
    expect(isValidCoordinate(91, 0), isFalse);
    expect(isValidCoordinate(double.nan, 0), isFalse);
  });

  test('RouteOverlay draws casing plus highlighted line, and nothing for a single point', () {
    expect(RouteOverlay.fromEncoded('_p~iF~ps|U_ulLnnqC'), hasLength(2));
    expect(RouteOverlay.fromEncoded('_p~iF~ps|U', selected: false), isEmpty);
    expect(RouteOverlay.fromEncoded('_p~iF~ps|U_ulLnnqC', selected: false), hasLength(1));
  });
}
