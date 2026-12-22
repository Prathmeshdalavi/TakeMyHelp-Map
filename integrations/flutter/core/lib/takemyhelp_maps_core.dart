/// Shared Google Maps SDK for Flutter layer for TakeMyHelp customer and worker apps.
///
/// This package owns mapping only: rendering, camera, markers, polylines, device location.
/// Business workflows (bookings, accounts, payments) stay in the host applications.
library;

export 'src/location_service.dart';
export 'src/location_throttle.dart';
export 'src/map_controller.dart';
export 'src/map_view.dart';
export 'src/polyline_codec.dart';
export 'src/route_overlay.dart';
