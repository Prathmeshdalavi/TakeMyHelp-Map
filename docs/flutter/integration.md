# Flutter integration guide

## Package structure

```
integrations/flutter/
  core/      TmhMapView, TmhMapController, LocationService, LocationThrottle, RouteOverlay, decodePolyline
  customer/  CustomerLocationPicker, searchRadiusCircle
  worker/    WorkerLocationPublisher
```

## Map widget and camera

```dart
TmhMapView(
  initialTarget: const LatLng(19.07, 72.87),
  markers: markers,
  polylines: RouteOverlay.fromEncoded(route.encodedPolyline),
  onTap: (p) => selectLocation(p),
  onMapCreated: (c) => controller = c,   // c.animateTo(...), c.fitBounds(points)
);
```

## Location and permissions

`LocationService.locate()` asks for permission once, then returns a validated fix or throws `LocationException` with a clear failure (`permissionDenied`, `permissionDeniedForever`, `serviceDisabled`, `timeout`, `unavailable`, `invalid`). Show the message and, for `permissionDeniedForever`, offer `gateway.openAppSettings()`.

Android `AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<!-- Worker app only, for updates with the screen off -->
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_LOCATION" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<application>
  <meta-data android:name="com.google.android.geo.API_KEY" android:value="${MAPS_API_KEY}" />
</application>
```

Inject `MAPS_API_KEY` through `local.properties` / CI (`manifestPlaceholders`), never hard-coded.

iOS `Info.plist` and `AppDelegate`:

```xml
<key>NSLocationWhenInUseUsageDescription</key><string>Shows helpers and your position on the map.</string>
<!-- Worker app only -->
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key><string>Shares your live position during a visit.</string>
<key>UIBackgroundModes</key><array><string>location</string></array>
```

`GMSServices.provideAPIKey(...)` reads the iOS key from a build configuration (xcconfig), not from source.

## Markers, routes, radius

- Markers: build `Marker` objects in the app from data the app is allowed to show. Never place a worker marker without backend-approved coordinates.
- Route: `RouteOverlay.fromEncoded(encoded)` draws a white casing plus an orange line.
- Radius: `searchRadiusCircle(center, radiusKm: 3)`, clamped to 1-5 km.

## Worker publishing

```dart
final publisher = WorkerLocationPublisher(
  publish: (fix) => api.sendLocation(fix.lat, fix.lng),   // host decides the transport
  foreground: const ForegroundNotice(title: 'TakeMyHelp', text: 'Sharing location for your visit'),
);
await publisher.start();     // throws LocationException without permission
publisher.setActive(true);   // 5 s interval during a live visit, 30 s otherwise
```

Fixes are sent only when the worker moved at least 20 m or the interval elapsed.
