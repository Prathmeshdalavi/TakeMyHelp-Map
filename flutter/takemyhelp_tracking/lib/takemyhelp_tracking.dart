/// Customer tracking of an assigned helper.
///
/// The package holds no token, key or storage and calls no web service. The app supplies the data
/// through a [TrackingSource].
library;

export 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart' show LatLng;

export 'src/data/tracking_models.dart';
export 'src/data/tracking_source.dart';
export 'src/state/freshness.dart';
export 'src/state/tracking_controller.dart';
export 'src/state/view_state.dart';
export 'src/theme/tracking_theme.dart';
export 'src/data/location.dart';
export 'src/map/google_map_surface.dart' show googleTrackingMap;
export 'src/map/map_surface.dart';
export 'src/ui/tracking_screen.dart';
