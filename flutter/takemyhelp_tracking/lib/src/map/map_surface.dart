import 'package:flutter/widgets.dart';
import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

import '../state/view_state.dart';
import '../theme/tracking_theme.dart';

/// The camera operations the screen uses, so that they can be tested without a native map.
abstract interface class TrackingMapDriver {
  /// Frames all [points], [margin] logical pixels inside the padded map.
  Future<void> fit(List<LatLng> points, double margin);
  Future<void> center(LatLng point, {double? zoom});

  /// Whether [point] is on the part of the map that nothing covers.
  Future<bool> sees(LatLng point);
  Future<void> zoomIn();
  Future<void> zoomOut();
}

/// What the map draws.
@immutable
class TrackingMapData {
  const TrackingMapData({
    this.home,
    this.helper,
    this.heading = 0,
    this.helperStyle = HelperMarkerStyle.hidden,
    this.helperOpacity = 1,
    this.route = const [],
    this.routeDimmed = false,
    this.showMyLocation = false,
    this.padding = EdgeInsets.zero,
    this.theme = const TrackingTheme.takeMyHelp(),
  });

  final LatLng? home;
  final LatLng? helper;
  final double heading;
  final HelperMarkerStyle helperStyle;

  /// Lower when faded, and in between while it changes.
  final double helperOpacity;

  /// Empty when no route may be shown.
  final List<LatLng> route;
  final bool routeDimmed;

  /// The platform's blue dot. True only once the location has been read.
  final bool showMyLocation;

  /// The part of the map covered by the cards.
  final EdgeInsets padding;
  final TrackingTheme theme;
}

/// Builds the map. Apps keep the default; tests give a stand-in.
typedef TrackingMapBuilder = Widget Function(
  BuildContext context,
  TrackingMapData data,
  ValueChanged<TrackingMapDriver> onReady,
);
