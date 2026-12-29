import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;

/// Decodes a Google encoded polyline (precision 5), e.g. from the Routes API.
List<LatLng> decodePolyline(String encoded) {
  final points = <LatLng>[];
  var index = 0;
  var lat = 0;
  var lng = 0;

  int readDelta() {
    var result = 0;
    var shift = 0;
    int byte;
    do {
      if (index >= encoded.length) throw const FormatException('Truncated polyline');
      byte = encoded.codeUnitAt(index++) - 63;
      result |= (byte & 0x1f) << shift;
      shift += 5;
    } while (byte >= 0x20);
    return (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
  }

  while (index < encoded.length) {
    lat += readDelta();
    lng += readDelta();
    points.add(LatLng(lat / 1e5, lng / 1e5));
  }
  return points;
}

/// True when the pair is a plausible WGS84 coordinate.
bool isValidCoordinate(double lat, double lng) =>
    lat.isFinite && lng.isFinite && lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180;
