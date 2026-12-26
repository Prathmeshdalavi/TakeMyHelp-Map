import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

/// Where the visit stands.
enum TrackingStage { assigned, onTheWay, arrived, completed, cancelled }

/// The customer phone's link to the source. Says nothing about the helper.
enum TrackingConnection { connecting, live, reconnecting, offline }

/// What the customer may know about the helper. No phone number: calling is the app's callback.
class HelperSummary {
  const HelperSummary({
    required this.firstName,
    this.rating,
    this.photoUrl,
    this.serviceName,
  });

  final String firstName;
  final double? rating;
  final String? photoUrl;
  final String? serviceName;

  @override
  bool operator ==(Object other) =>
      other is HelperSummary &&
      other.firstName == firstName &&
      other.rating == rating &&
      other.photoUrl == photoUrl &&
      other.serviceName == serviceName;

  @override
  int get hashCode => Object.hash(firstName, rating, photoUrl, serviceName);
}

/// One reported position of the helper.
class HelperFix {
  const HelperFix({
    required this.position,
    required this.recordedAt,
    this.headingDegrees,
  });

  final LatLng position;

  /// In this phone's clock. A source that receives server times converts them, or a phone with a
  /// wrong clock would see every position as old.
  final DateTime recordedAt;
  final double? headingDegrees;
}

/// The road still to travel, as the source computed it. The package never estimates one.
class RouteEstimate {
  const RouteEstimate({
    required this.path,
    required this.remainingMeters,
    required this.remaining,
    required this.computedAt,
  });

  final List<LatLng> path;
  final int remainingMeters;
  final Duration remaining;
  final DateTime computedAt;

  bool get isValid =>
      path.length >= 2 &&
      path.every((p) => p.isValid) &&
      remainingMeters >= 0 &&
      !remaining.isNegative;
}

/// Everything known about one visit at one moment.
class TrackingSnapshot {
  const TrackingSnapshot({
    required this.assignmentId,
    required this.stage,
    required this.home,
    required this.helper,
    this.addressLabel,
    this.fix,
    this.route,
    this.helperSharing = true,
  });

  /// Changes when another helper takes the visit, so that nothing of the previous one is kept.
  final String assignmentId;
  final TrackingStage stage;
  final LatLng home;
  final String? addressLabel;
  final HelperSummary helper;
  final HelperFix? fix;
  final RouteEstimate? route;

  /// False when the source knows the helper has stopped sharing their position.
  final bool helperSharing;

  TrackingSnapshot withPosition(HelperFix? fix, RouteEstimate? route) =>
      TrackingSnapshot(
        assignmentId: assignmentId,
        stage: stage,
        home: home,
        addressLabel: addressLabel,
        helper: helper,
        fix: fix,
        route: route,
        helperSharing: helperSharing,
      );
}

/// What a source reports: the connection, and the last snapshot it has.
class TrackingUpdate {
  const TrackingUpdate(this.connection, [this.snapshot]);

  final TrackingConnection connection;

  /// Null when this update is about the connection only.
  final TrackingSnapshot? snapshot;
}
