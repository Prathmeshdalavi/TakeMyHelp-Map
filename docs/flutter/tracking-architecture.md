# Customer tracking: Flutter module architecture (Phase 1 proposal)

Status: **approved** (2026-12-26). Built: `data`, `state`, `theme`, `map`, `ui` and the mock source. Differences from the
plan below: `camera.dart` holds the camera policy, `google_map_surface.dart` the native map, and `status_card.dart`
includes the arrival banner; `marker_motion.dart` moves the helper marker, and `ui/motion.dart` holds the transitions and shimmer. Screens and behaviour: [tracking-ui-spec.md](tracking-ui-spec.md).
Real-map results: [tracking-phase6-test-report.md](tracking-phase6-test-report.md).

## 1. Package choice

A new package, `flutter/takemyhelp_tracking`, beside `takemyhelp_maps`.

| Option                        | Verdict                                                                                                                                                    |
| ----------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **New package**               | Chosen. Independent, and the existing package and its tests stay as they are                                                                               |
| Extend `takemyhelp_maps`      | Its `TmhMapView` has no route lines, map padding or touch detection, and rebuilds the view on every marker change. Changing that risks the location picker |
| Build inside the customer app | Ruled out for this phase                                                                                                                                   |

It does **not** depend on `takemyhelp_maps`. It borrows its patterns: a replaceable map surface for tests, a
small camera driver, and words for location failures.

| Dependency                    | Why                                         | Already used here |
| ----------------------------- | ------------------------------------------- | ----------------- |
| `flutter`                     |                                             | yes               |
| `material_ui ^1.11.1`         | The apps use the decoupled Material library | yes               |
| `google_maps_flutter ^2.20.0` | Native map                                  | yes               |
| `takemyhelp_maps_host` (path) | `LatLng`                                    | yes               |

No state management, geolocation, connectivity or animation package. SDK `^3.13.7`, Flutter `>=3.47.0`.

## 2. Layout

```
flutter/takemyhelp_tracking/
  lib/takemyhelp_tracking.dart      public exports
  lib/src/data/      tracking_models.dart, tracking_source.dart
  lib/src/state/     tracking_controller.dart, view_state.dart, freshness.dart
  lib/src/map/       map_surface.dart, camera_policy.dart, marker_motion.dart,
                     marker_icons.dart, route_geometry.dart
  lib/src/ui/        tracking_screen.dart, status_card.dart, helper_sheet.dart,
                     map_controls.dart, banners.dart, state_views.dart
  lib/src/theme/     tracking_theme.dart
  test/
  example/lib/       main.dart, scenario_picker.dart
  example/lib/mock/  mock_tracking_source.dart, mumbai_route.dart
```

Mock data lives only in `example/`, so it cannot ship inside an app.

Dependencies point one way: `ui` and `map` read `state`; `state` reads `data`; `data` imports no Flutter
widgets.

## 3. Data boundary

```dart
abstract interface class TrackingSource {
  Stream<TrackingUpdate> watch();   // snapshot and connection changes
  Future<void> retry();
  void dispose();
}

class TrackingUpdate {
  final TrackingConnection connection; // connecting, live, reconnecting, offline
  final TrackingSnapshot? snapshot;    // last known; kept while offline
}

class TrackingSnapshot {
  final TrackingStage stage;           // assigned, onTheWay, arrived, completed, cancelled
  final LatLng home;
  final String? addressLabel;
  final HelperSummary helper;          // firstName, rating?, photoUrl?, serviceName?
  final HelperFix? fix;                // position, headingDegrees?, recordedAt (phone clock)
  final String assignmentId;           // changes with the helper
  final bool helperSharing;            // false: stopped sharing
  final RouteEstimate? route;          // path, remainingMeters, remaining, computedAt
}
```

- ETA and distance come from the source. The screen never calculates an arrival time from a straight line.
- Invalid coordinates and positions older than the one shown are ignored.
- Ages use an injected clock, so stale and offline are testable.

## 4. State

`TrackingController` (a `ChangeNotifier`) turns updates and a one-second tick into a `TrackingViewState`,
applying the precedence in the specification. It exposes two other listenables so that movement does not
rebuild cards: the helper position (animated from Phase 4) and, from Phase 4, the camera mode (`following` or
`free`). The host may use any
state library around it.

## 5. Components

| Component                                         | Responsibility                                                     | Tested by              |
| ------------------------------------------------- | ------------------------------------------------------------------ | ---------------------- |
| `TrackingScreen`                                  | Public entry; layout, safe areas, lifecycle                        | Widget tests per state |
| `StatusCard`                                      | Headline, ETA, distance, last update                               | Widget, text scale     |
| `HelperSheet`                                     | Three snap points, helper details, callbacks                       | Widget, drag           |
| `MapControls`, `FollowPill`                       | Zoom, my location, show route                                      | Widget                 |
| `ConnectionBanner`, `ArrivalBanner`, `StateViews` | Section 6 of the specification                                     | Widget                 |
| `TrackingMapSurface`                              | The only file that builds `GoogleMap`; replaced by a fake in tests | Device check           |
| `CameraPolicy`                                    | Whether to move the camera, and where                              | Unit                   |
| `MarkerMotion`                                    | Interpolation along the route, heading, snap rules                 | Unit, fake time        |
| `FreshnessPolicy`                                 | Live, stale, offline                                               | Unit, fake clock       |
| `MarkerIcons`                                     | Draws the two markers at the device pixel ratio                    | Golden                 |
| `TrackingTheme`                                   | Tokens, overridable by the host                                    | Contrast unit test     |

## 6. Map behaviour to build carefully

| Point                                                       | Plan                                                                                                                         |
| ----------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| The plugin's camera-move callback does not say who moved it | Treat a pointer down on a `Listener` around the map as the customer taking control                                           |
| Sheet and card cover the map                                | Set `GoogleMap.padding`. Check on a device that changing it does not move the camera in free mode; if it does, keep it fixed |
| No built-in marker animation                                | One `AnimationController`, at most 30 updates a second, rebuilding only the map layer; paused in the background              |
| Fitting bounds before layout fails                          | Fit after the map is created and laid out                                                                                    |
| Styling                                                     | A JSON `style` on `GoogleMap`, no Map ID, so no Cloud styling or Map ID is needed. Confirm on a device                       |
| A rejected key raises no Dart error                         | Only visible on a device; a loading timeout covers a map that never appears                                                  |

## 7. Google Maps configuration

| Need                                                               | State on 2026-12-26                                                                                                                                            |
| ------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Existing web key and Map ID (`apps/web/.env.local`)                | **Cannot serve the Android or iOS app.** Mobile needs its own keys                                                                                             |
| Android key: Maps SDK for Android, restricted to package and SHA-1 | **Not set** in the example's `local.properties`                                                                                                                |
| Key wiring                                                         | The example of `takemyhelp_maps` already reads `MAPS_ANDROID_KEY` from the environment or gitignored `local.properties`; the tracking example will do the same |
| iOS key                                                            | Not set, and iOS needs a Mac to build                                                                                                                          |
| Routes, Places, Geocoding APIs                                     | Not needed with mock data                                                                                                                                      |

No key is committed or printed. Creating the key is an owner action.

## 8. Toolchain

| Item            | Finding                                                                                           |
| --------------- | ------------------------------------------------------------------------------------------------- |
| Flutter         | 3.47.8 stable at `C:\src\flutter` (read from its version file; the `flutter` command was not run) |
| Dart            | 3.13.7; `dart --version` ran                                                                      |
| Android SDK     | `%LOCALAPPDATA%\Android\sdk` (from `local.properties`)                                            |
| Plugin versions | `google_maps_flutter` 2.20.1 is in an earlier cache at `D:\tmh-maps-phase2\pub-cache`             |

Implementation needs `flutter pub get`, `test` and `build`. `PUB_CACHE`, `GRADLE_USER_HOME` and temp folders
can be set to D:, but the Flutter SDK still writes into its own folder on C: and may write settings under the
user profile. **This needs the owner's approval before Phase 2.**
