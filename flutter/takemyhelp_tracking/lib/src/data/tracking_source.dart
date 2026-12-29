import 'tracking_models.dart';

/// Where tracking data comes from. The app writes one; the example has a mock.
///
/// Whoever creates a source disposes it.
abstract interface class TrackingSource {
  /// A new stream on each call. An error, or the stream closing before the visit is over, means
  /// tracking has failed.
  Stream<TrackingUpdate> watch();

  /// Prepares another attempt. [watch] is called again afterwards.
  Future<void> retry();

  void dispose();
}
