# takemyhelp_tracking

Customer tracking of an assigned helper. **Phase 6:** the screen, map layer, marker movement, following camera, transitions, state rules and mock data. It has been run
against a real map on one Android phone ([results](../../docs/flutter/tracking-phase6-test-report.md)), with sample
data only. iOS has not been built.

| Piece                | Purpose                                                                   |
| -------------------- | ------------------------------------------------------------------------- |
| `TrackingSource`     | Where data comes from; the app writes one                                 |
| `TrackingController` | Turns updates and the passing of time into a `TrackingViewState`          |
| `TrackingViewState`  | Headline state, marker style, arrival time and distance, or their absence |
| `FreshnessPolicy`    | Live below 60 s, stale up to 5 min, offline after that                    |
| `TrackingTheme`      | Brand colours                                                             |
| `example/lib/mock/`  | Sample scenarios; not part of the package                                 |

## Using the screen

```dart
TrackingScreen(source: source, onBack: back, onCallHelper: call, locate: myPosition)
```

A button whose callback is null is not shown. `locate` asks for permission itself and throws
`TrackingLocationException`. `mapBuilder` replaces the native map in tests.

## Writing a source

- Give `HelperFix.recordedAt` in the phone's clock: convert server times first.
- Change `TrackingSnapshot.assignmentId` when another helper takes the visit.
- Send `route` only when it was really computed. No route means no arrival time on screen.
- An error, or the stream closing before the visit ends, shows as a failure.
- Dispose the source yourself; the controller does not.

## Checks

```
flutter pub get
flutter analyze
flutter test
```

Run the same in `example/` for the mock scenarios.
