/// How far a helper position can be trusted.
enum Freshness { live, stale, offline }

class FreshnessPolicy {
  const FreshnessPolicy({
    this.staleAfter = const Duration(seconds: 60),
    this.offlineAfter = const Duration(minutes: 5),
  });

  final Duration staleAfter;
  final Duration offlineAfter;

  /// A time stamped further ahead than this is a clock fault, as the backend also treats it.
  static const Duration clockSkew = Duration(minutes: 1);

  /// Live below [staleAfter]; stale up to and including [offlineAfter]; offline after that.
  Freshness of(DateTime recordedAt, DateTime now) {
    final age = now.difference(recordedAt);
    if (age < -clockSkew) return Freshness.stale;
    if (age < staleAfter) return Freshness.live;
    return age <= offlineAfter ? Freshness.stale : Freshness.offline;
  }
}
