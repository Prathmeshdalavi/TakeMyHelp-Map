# takemyhelp_tracking example

Runs the tracking screen with **sample** data on a real Google map. No backend.

Keys are never committed.

- Android: set `MAPS_ANDROID_KEY` in the environment or in `android/local.properties`.
  Restrict the key to **Maps SDK for Android**, package `com.takemyhelp.tracking_example` and the
  signing certificate's SHA-1.
- iOS: create `ios/Flutter/Secrets.xcconfig` with `MAPS_IOS_KEY=...`, restricted to
  **Maps SDK for iOS** and bundle id `com.takemyhelp.trackingExample`.

```bash
flutter pub get
flutter run
```

The list also changes text size and orientation inside the app, and can leave the map unloaded to
show the failure state.
