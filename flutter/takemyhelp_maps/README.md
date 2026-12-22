# takemyhelp_maps

Native Google Maps components (Android and iOS) for the TakeMyHelp Flutter apps. Contract version 1,
owned by the main application: `docs/maps-api-contract.md` in `helper-app`.

## What is in it

| Piece                            | Purpose                                                          |
| -------------------------------- | ---------------------------------------------------------------- |
| `TmhMapView`                     | Map with markers, zoom buttons, loading and error states         |
| `TmhLocationPicker`              | Tap, drag or current location; shows whether the point is served |
| `LocationPickerController`       | The picker's state, usable without the widget                    |
| `MarkerController`, `MapsMarker` | Add, update and remove pins                                      |
| `MapsCameraController`           | Move, zoom, fit; skips moves that change nothing                 |
| `DeviceLocationService`          | One permission-aware position fix, while in use only             |
| `ServiceabilityClient`           | `/zones/check` through the host's `MapsHostApi`                  |

The package reads one backend path, `/zones/check`, through `MapsHostApi`. It holds no token, key or
storage, and calls no Google web service.

## Adding it to an app (changes in the app's repository)

**1. Dependency and override.** The override is required: the package points at its own mirror of
`takemyhelp_maps_host`, and the app must supply its real one.

```yaml
dependencies:
  takemyhelp_maps:
    git:
      url: https://github.com/Prathmeshdalavi/TakeMyHelp-Map.git
      path: flutter/takemyhelp_maps
      ref: <tag or commit>

dependency_overrides:
  takemyhelp_maps_host:
    path: ../packages/takemyhelp_maps_host
```

**2. Use it** where the app has a signed-in host API:

```dart
final host = ref.watch(mapsHostApiProvider);
if (!MapsConfig.enabled || host == null || !isMapsContractCompatible) {
  return const ExistingAddressLocation(); // keep the current screen
}
return SizedBox(
  height: 420,
  child: TmhLocationPicker(
    host: host,
    value: pin, // LatLng? from takemyhelp_maps
    onChanged: (at) => setState(() => pin = at),
    // Optional: reuse the app's own location rules.
    locate: () async {
      final at = await ref.read(currentLocationProvider)();
      return LatLng(at.latitude, at.longitude);
    },
  ),
);
```

A custom `locate` should throw `LocationException`; any other error is shown as a generic message.

`onChanged` is called as soon as a point is known, before the service area has been checked. A position
that arrives after a newer tap, a new `value` or disabling the picker is dropped.

**3. Android key.** In `AndroidManifest.xml`, inside `<application>`, with `mapsAndroidKey` set as a
manifest placeholder from an uncommitted source (see `example/android/app/build.gradle.kts`). Google's
own guide uses its Secrets Gradle Plugin for this; either keeps the key out of Git.

```xml
<meta-data android:name="com.google.android.geo.API_KEY" android:value="${mapsAndroidKey}" />
```

**4. iOS key.** Call `GMSServices.provideAPIKey` in `AppDelegate` before any map is created, reading the key
from a gitignored `xcconfig` through `Info.plist` (see `example/ios`). The maps plugin needs iOS 15.0.

**5. Location permission.** Needed for "Use my current location". The customer app already declares it. The
**worker app declares none** on either platform: add the Android coarse and fine location permissions and
`NSLocationWhenInUseUsageDescription` first. No background permission is needed.

## Google Cloud keys

|                         | Android key               | iOS key               |
| ----------------------- | ------------------------- | --------------------- |
| API restriction         | Maps SDK for Android only | Maps SDK for iOS only |
| Application restriction | package name and SHA-1    | bundle id             |

- Register the SHA-1 of every certificate the app is signed with: debug, release and, with Play App
  Signing, Google's signing certificate.
- App ids: `com.takemyhelp.customer`, `com.takemyhelp.worker`, and `com.takemyhelp.maps_example` here.
- Google recommends a separate key per app. Never use the web key or the server key in an app.
- A key inside an app can be extracted; the restrictions are what protect it.

## What has and has not been verified

**Verified** on a Windows PC: unit and widget tests with a fake map, the customer app's tests with the
package added, Android debug builds, and that a placeholder key value reaches the merged manifest.

**Not verified** on any device: map tiles, gestures, the location permission dialogs, release builds,
anything on iOS, and what happens with a missing, wrong or wrongly restricted key. Expect no map in
those key cases, possibly a crash rather than a blank view, and check each one before release. The plugin
gives the package no error to show for a rejected key.

## Limits

- **Addresses and autocomplete** are not in contract v1. `addressResolver` is an optional function the
  app may supply; the package never looks addresses up itself.
- **`host`, `locate` and `addressResolver`** are read when the picker is first built. Give the widget a
  new `key` to replace them.
- **Nearby experts** carry no coordinates, so none are drawn.
- **Zones are not drawn**: neither app has a readable zone path.
