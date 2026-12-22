import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

/// Whether a point is inside the service area, asked through the host's own client.
///
/// `/zones/check` is the one path both the customer and the worker app allow.
class ServiceabilityClient {
  const ServiceabilityClient(this._host);

  static const String path = '/zones/check';

  final MapsHostApi _host;

  /// Throws [MapsApiException] when the request fails or the answer is not understood.
  Future<bool> isServiceable(LatLng at) async {
    final Object? data;
    try {
      data = await _host.get(
        path,
        query: {'latitude': at.latitude, 'longitude': at.longitude},
      );
    } on MapsApiException {
      rethrow;
    } catch (_) {
      // A host that lets another error through must not leak it into the map.
      throw const MapsApiException(
        0,
        'UNKNOWN',
        'The request could not be completed.',
      );
    }
    if (data case {'serviceable': final bool serviceable}) return serviceable;
    throw const MapsApiException(
      0,
      'UNEXPECTED_RESPONSE',
      'The service area answer was not understood.',
    );
  }
}
