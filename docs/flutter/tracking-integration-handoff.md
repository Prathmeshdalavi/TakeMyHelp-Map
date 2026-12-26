# Customer tracking: integration handoff plan

For later. Nothing in the customer app or backend is changed now.

## 1. What the app will write

```dart
TrackingScreen(
  source: BookingTrackingSource(host, bookingId), // written in the app
  onBack: () => context.pop(),
  onHelp: openSupport,
  onCallHelper: phone == null ? null : () => dial(phone),
  onViewBooking: () => context.pop(),
  locate: currentLocation,            // optional; throws TrackingLocationException
  onOpenSettings: openAppSettings,    // optional
  onOpenLocationSettings: openLocationSettings,
  theme: const TrackingTheme.takeMyHelp(),
)
```

## 2. Steps

1. Add the package by Git reference and override `takemyhelp_maps_host` with the app's own copy, as for
   `takemyhelp_maps`.
2. Add the Android manifest key from an uncommitted placeholder; for iOS call `GMSServices.provideAPIKey`
   (iOS 15 or later). Location permissions are already declared on Android.
3. Write `BookingTrackingSource` over `MapsHostApi`, polling every 5 to 10 s while visible.
4. Open the screen from booking details for assigned and arrived bookings, behind a flag, keeping the current
   view as the fallback.
5. Check on real devices.

`instant_map.dart` in the app is painted artwork with demo helpers; this screen does not replace it.

## 3. Missing in the main application

| Gap                            | Today                                                                  | Needed                                                                                                                      |
| ------------------------------ | ---------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- |
| Helper position for a customer | No endpoint                                                            | Read path for the customer's own assigned booking only, only while live, for example `/customers/me/bookings/{id}/tracking` |
| Contract                       | Not an allowed `MapsHostApi` path                                      | Add it; raise the contract version in both mirrors                                                                          |
| Worker positions               | The worker app sends none                                              | Publish while on a job, with the worker's permission                                                                        |
| "On the way"                   | Statuses are `ASSIGNED`, `ARRIVED`, `IN_PROGRESS`; none for travelling | A new signal, or derive it from fresh movement (owner's choice)                                                             |
| Route and ETA                  | Backend route result may be simulated                                  | Server-side Routes API; send nothing when unknown                                                                           |
| Home coordinates               | An address may have none                                               | No tracking map without them; keep the current view                                                                         |

Helper details: send the first name only for this screen. Booking details already give the phone number while
a visit is live; it stays in the app.

## 4. Known differences

The app's theme uses `#EA580C`; this screen uses `#FF6200` as requested. The app can pass its own theme if the
two should match.
