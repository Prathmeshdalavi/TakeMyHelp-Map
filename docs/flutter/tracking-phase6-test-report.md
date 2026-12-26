# Phase 6: real-map test report

Tested 2026-12-26 on a physical phone: moto g06 power, Android 15, 720 × 1640, arm64. Sample tracking data
throughout; no backend. Screenshots are kept outside the repository, because some show the tester's location.

## Configuration

| Item          | Value                                                                                       |
| ------------- | ------------------------------------------------------------------------------------------- |
| Example app   | `flutter/takemyhelp_tracking/example`, id `com.takemyhelp.tracking_example`                 |
| Android key   | `MAPS_ANDROID_KEY` in the environment or the Git-ignored `android/local.properties`         |
| iOS key       | `MAPS_IOS_KEY` in the Git-ignored `ios/Flutter/Secrets.xcconfig`                            |
| Google Cloud  | Maps SDK for Android only; key restricted to the app id and signing SHA-1; billing required |
| Android build | Debug and profile APKs build; `minSdk` 24, `targetSdk` 36                                   |

## Results

| Area                                                                                                  | Result on the phone                                   |
| ----------------------------------------------------------------------------------------------------- | ----------------------------------------------------- |
| Map tiles, helper and home markers, route                                                             | Passed                                                |
| Marker movement                                                                                       | Passed: successive positions between updates          |
| Zoom, manual movement, `Show route`, following                                                        | Passed                                                |
| Helper stays clear of the sheet, half and expanded                                                    | Passed in portrait, after the fix below               |
| Stale, stopped sharing, offline, reconnecting, no route, waiting, cancelled, failed, loading, arrived | Passed                                                |
| Map failure                                                                                           | Passed with a simulated map that never loads          |
| `★` and `→`                                                                                           | Passed                                                |
| Text size 1.3 and 2.0                                                                                 | Passed: no clipping or overflow seen                  |
| Location: refused, blocked, `Open settings`, approximate                                              | Passed                                                |
| Location: precise                                                                                     | Passed on the first build of this phase; not repeated |
| Landscape (side panel, added after the first run)                                                     | Passed, see below                                     |

Offline, stopped sharing and the rest come from the sample source; the phone's own network was not switched off.
The state shown after five minutes without a position was not waited for; it looks like stopped sharing.

## Landscape

The first run failed: the full-width card hid the home marker, most of the route and the zoom-in button. Landscape
now has a panel at the left holding Back, the status card and the helper sheet, with the map and its controls
beside it. Portrait is unchanged.

Seen on the phone, debug build: home marker, route, helper and all controls clear; following; sheet at half and
expanded without covering the map; zoom, manual movement and `Show route`; offline, stale, arrived, the blocked
location explanation; text size 2.0.

Widget tests cover six screen sizes from 568 × 320 to 1280 × 800, with system bars on either side, at text size
1.0, 1.3 and 2.0, and turning the phone and back.

Not seen on the phone in landscape: waiting, stopped sharing, no route, cancelled, failed, loading, map failure,
and text size 1.3. On small screens with large text the card scrolls, and the helper's photo is left out.

## Performance (profile build)

| Measure                                  | Result                                                                 |
| ---------------------------------------- | ---------------------------------------------------------------------- |
| App launch (`am start -W`)               | 1.2 to 1.7 s                                                           |
| Screen opened to map object created      | About 1.0 s                                                            |
| Full map with markers, app data cleared  | Between 3.3 and 5.1 s in two runs; a third still had no tiles at 4.5 s |
| Full map with markers, tiles cached      | Between 1.6 and 2.3 s, one run                                         |
| Flutter frames while the helper moves    | Build p50 0.7 ms, raster p50 4 ms, p99 about 10 ms                     |
| Round trip of one call to the native map | 40 to 250 ms while the marker glides; about 5 ms when still            |

Screen times come from screenshots about 1.7 s apart, so they are coarse. Flutter frame times do not include
the native map's own drawing. The debug build is several times slower to respond to the camera.

## Found on the phone and fixed

- Sheet at half or expanded covered the helper: padding now follows the sheet, and the camera moves after the
  map has its new padding.
- The loading spinner could stay over a loaded map until the next update.
- In landscape the system navigation bar covered `Call`, help and the map buttons.
- The 3D building layer is switched off.

## Open

1. **Darker land at some zoom levels:** around zoom 16 to 17 the native map shades land from `#ececec` to
   `#cacaca` or darker, while roads and water keep their colours. Switching off buildings and restyling land did
   not remove it. A cloud map style (Map ID) is untried.
2. **Map commands lag while the marker glides**, because every step is sent to the native map. Sending fewer
   steps would help, at some cost in smoothness. In the debug build, a sheet raised to half can hide the helper for several seconds
   before the map is framed again; in the profile build it was about 3 s at most.
3. After a failed load the sheet's placeholders keep shimmering.
4. **iOS:** project files and key setup exist; nothing was built or run, which needs a Mac with Xcode.
5. Not tested: other phones, a release build, real loss of network, the phone's location switched off.
