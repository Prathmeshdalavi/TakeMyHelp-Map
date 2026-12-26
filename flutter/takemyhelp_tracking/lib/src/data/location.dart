/// Why the customer's own position could not be read. Tracking does not depend on it.
enum TrackingLocationProblem { denied, blocked, serviceOff, unavailable }

/// Thrown by the app's `locate` callback.
class TrackingLocationException implements Exception {
  const TrackingLocationException(this.problem);

  final TrackingLocationProblem problem;

  @override
  String toString() => 'TrackingLocationException(${problem.name})';
}
