/// Bumped when a change would break an older Maps package. Mirrors MAPS_CONTRACT_VERSION on the web side.
const int mapsContractVersion = 1;

/// A failed request, with nothing in it that could carry a credential.
class MapsApiException implements Exception {
  const MapsApiException(this.status, this.code, this.message);

  final int status;
  final String code;
  final String message;

  @override
  String toString() => 'MapsApiException($status, $code): $message';
}

/// What the Maps package may ask of the backend. Read-only, and only for paths the app allowed.
abstract interface class MapsHostApi {
  /// The response `data`, already unwrapped from the `{success, data, error}` envelope.
  Future<Object?> get(String path, {Map<String, Object>? query});
}

/// The app's own authenticated GET. It adds the bearer token itself; the token never reaches this package.
typedef AuthenticatedGet =
    Future<Object?> Function(String path, Map<String, Object>? query);

/// Turns the app's own exception type into a [MapsApiException], or returns null when it is not one.
typedef ErrorShaper = MapsApiException? Function(Object error);

/// Wraps an app's authenticated GET so the Maps package can use only [allowedPaths].
class AllowlistedMapsHostApi implements MapsHostApi {
  AllowlistedMapsHostApi({
    required Iterable<String> allowedPaths,
    required this._get,
    this._shapeError,
  }) : _allowed = Set.unmodifiable(allowedPaths);

  final Set<String> _allowed;
  final AuthenticatedGet _get;
  final ErrorShaper? _shapeError;

  @override
  Future<Object?> get(String path, {Map<String, Object>? query}) async {
    if (!_allowed.contains(path)) {
      throw const MapsApiException(
        403,
        'PATH_NOT_ALLOWED',
        'The map may not read that.',
      );
    }
    try {
      return await _get(path, query);
    } on MapsApiException {
      rethrow;
    } catch (error) {
      throw _shapeError?.call(error) ??
          const MapsApiException(
            0,
            'UNKNOWN',
            'The request could not be completed.',
          );
    }
  }
}
