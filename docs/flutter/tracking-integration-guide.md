# Customer tracking: API and integration guide

Phase 7 handoff for `flutter/takemyhelp_tracking`, at commit `9053fa6`. Written against the customer app at
`integration/milestone-4` (`e639fac`). Nothing in the TakeMyHelp application was changed.

> **Status, 29 December 2026.** The customer app now uses this package, with a tracking endpoint, a separate
> worker consent with withdrawal, and a server switch that is off by default. See `docs/maps-integration-setup.md`,
> section 0, in the TakeMyHelp repository; where it differs from this guide, it is the current one. The approval
> below is still needed before the switch is turned on.

> **Customer-visible live worker coordinates are NOT approved.** Do not send a worker's position or route to a
> customer, and do not switch customer tracking on, until product and legal have approved it and section 2 is in
> place. No backend endpoint for tracking exists.

The package and its approved mock-up can draw a moving helper. That is a design, tested with mock data. It is not
approval to share anyone's location.

## 1. Privacy blockers

Each needs legal and product approval. None of the texts below has been changed.

| #   | Blocker                                                                                                                                                                                  | Where                                                              |
| --- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------ |
| P1  | The worker is told location is collected "to offer you jobs nearby and to check that you have arrived at a job". Customers seeing it is not mentioned                                    | `mobile/worker_app/.../jobs/presentation/location_disclosure.dart` |
| P2  | The required privacy policy text says customers see a first name, rating and rounded distance, "never coordinates". Live tracking contradicts it                                         | `docs/location-and-push-release.md`, "Before store release"        |
| P3  | The website privacy policy is an empty draft (roadmap item 6.7, blocked)                                                                                                                 | `website/src/app/privacy/page.tsx`                                 |
| P4  | Consent is remembered only on the worker's phone, as their number: no version, no server record. A changed disclosure would not be shown again                                           | `mobile/worker_app/lib/core/location/location_consent.dart`        |
| P5  | The server accepts positions while a worker has an `ASSIGNED`, `ARRIVED` or `IN_PROGRESS` booking, even if offline. The app shares only while online, which is all the disclosure covers | `ExpertService.location`                                           |

The app repository's roadmap lists live tracking (item 5.4) as proposed and pending. That is not consent.

## 2. What must exist before any location is shared

Requirements for approval, not a description of anything built.

**Disclosure.** Shown to the worker before it takes effect, separate from the job-offer disclosure, in their
language. It says: who sees the position (the customer of the current booking only), what they see (position, and
route and arrival time if added), when it starts and ends, how long it is kept, and how to stop.

Draft wording, **not approved**:

> While you travel to a booking, that customer can see where you are on a map. It stops when you arrive, cancel, go
> offline or sign out. You can turn it off.

**Explicit informed consent.** An unticked, affirmative choice. It is not bundled with the offers disclosure or
the worker agreement. The server records who, which version and when. The backend already has a versioned
`consents` table with `POST /safety/consents`; whether it suits this needs backend review. The server sends a
position to a customer only while a current consent exists. Changed wording asks again.

**Withdrawal.** In the worker app, at any time, as easy as giving it. The server records it and stops serving the
position immediately. What withdrawal does to the worker's ability to take jobs is a product and legal decision.

**Sharing controls.**

- A visible "the customer can see your location" indicator while it is true, in the app and its notification.
- A way to stop for the current visit.
- Automatic end on arrival, completion, cancellation, reassignment, going offline and sign out.
- Only positions recorded after assignment, only to that booking's customer, never a history.
- No storing of the worker's position on the customer's phone.

**Records.** Position history is deleted after 30 days (`locationRetention`), appears in the worker's data export
and is deleted on account erasure. Policy text must say so and cover customer viewing.

## 3. Existing architecture and proposed additions

| Exists today                                                                                           | Proposed here, not built                                                                 |
| ------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------- |
| Maps module as a separate package, reading through `MapsHostApi` (read-only, exact allow-listed paths) | A second package, `takemyhelp_tracking`, given data by app code through `TrackingSource` |
| The app's `Backend`: authentication, envelope, token refresh                                           | The same, used by a new app class `BookingTrackingSource`                                |
| `GET /bookings/{id}`, customer only; returns no coordinates                                            | `GET /bookings/{id}/tracking`                                                            |
| `currentLocationProvider` with a 500 m accuracy limit                                                  | Used unchanged for the customer's own position                                           |
| Worker positions stored for offers and arrival checks                                                  | Nothing: **not** shown to customers                                                      |

The architecture document gives routes to the Maps module and records that maps needed no backend API change.
Tracking would need one, and any route work needs an owner (decision D6).

**Why an endpoint.** The screen needs the home coordinates, which the booking response does not return, and only
the helper's first name. If location is never approved, weigh whether a map of the customer's own home is worth
building at all.

**Why `Backend` and not `MapsHostApi`.** `MapsHostApi` serves the Maps package and matches exact paths, so it
cannot list a path containing a booking id. This source is app code, like the app's stores, so it uses `Backend`
and the tracking package never sees a client or token. No Maps contract file changes. If the owner wants tracking
behind the contract instead, a fixed path with a `bookingId` query could be allow-listed (decision D7).

## 4. Prerequisites

| Prerequisite                      | State on 26 December 2026                                                                                                                                                                                                            |
| --------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Product and legal approval        | **None**                                                                                                                                                                                                                             |
| Tracking endpoint                 | **Does not exist**                                                                                                                                                                                                                   |
| Tracking package reachable by Git | **Not pushed**                                                                                                                                                                                                                       |
| Target branch                     | `integration/milestone-4` recommended, not confirmed. It contains the commits of `main`, `feature/location-intelligence` and `feature/maps-module-integration`, but the project roadmap shows it not yet reviewed for `main` (PR #6) |
| Location recording on that branch | Present. The server stores the latest position, its time and a history row with the booking; it ignores (0, 0) and fixes over 50 m. The worker app sends about every 15 s while online                                               |

## 5. Public API

Import `package:takemyhelp_tracking/takemyhelp_tracking.dart`. The package holds no key or token and calls no web
service of its own.

### TrackingScreen

| Parameter                                           | Required | Meaning                                                                 |
| --------------------------------------------------- | -------- | ----------------------------------------------------------------------- |
| `source`                                            | Yes      | Where the data comes from. The screen never disposes it                 |
| `onBack`, `onHelp`, `onCallHelper`, `onViewBooking` | No       | A button whose callback is null is not shown                            |
| `locate`                                            | No       | Returns the customer's own position; throws `TrackingLocationException` |
| `onOpenSettings`, `onOpenLocationSettings`          | No       | Offered when location is blocked or switched off                        |
| `theme`                                             | No       | `TrackingTheme`; defaults to `#FF6200`, `#111111`, `#FFFFFF`            |
| `freshness`                                         | No       | `FreshnessPolicy`; live below 60 s, stale up to 5 min, then offline     |
| `loadTimeout`                                       | No       | 15 s, for the first data and for the map                                |
| `mapBuilder`                                        | No       | Replaces the native map, for tests                                      |
| `clock`                                             | No       | For tests                                                               |

Create the source **once**, for example in `initState`. The screen compares sources by identity: a new one on each
build restarts tracking and leaves the old one undisposed.

### TrackingSource

| Member                           | Contract                                                                                  |
| -------------------------------- | ----------------------------------------------------------------------------------------- |
| `Stream<TrackingUpdate> watch()` | A new stream on each call. An error, or closing before the visit ends, shows as a failure |
| `Future<void> retry()`           | Prepares another attempt; `watch()` is then called again                                  |
| `void dispose()`                 | Called by whoever created the source                                                      |

A lost or busy connection is not a stream error: send `TrackingUpdate(TrackingConnection.offline)` or
`reconnecting` and try later. The package does not pause the source in the background; the source must.

### Data

| Type               | Fields and rules                                                                                                                            |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------- |
| `TrackingUpdate`   | `connection`, and optionally a `snapshot`                                                                                                   |
| `TrackingSnapshot` | `assignmentId`, `stage`, `home` (required and valid, or the snapshot is ignored), `addressLabel`, `helper`, `fix`, `route`, `helperSharing` |
| `TrackingStage`    | `assigned`, `onTheWay`, `arrived`, `completed`, `cancelled`                                                                                 |
| `HelperSummary`    | `firstName`, `rating`, `photoUrl`, `serviceName`. No phone number                                                                           |
| `HelperFix`        | `position`, `recordedAt` in the phone's clock, `headingDegrees`. **Leave null: not approved**                                               |
| `RouteEstimate`    | `path`, `remainingMeters`, `remaining`, `computedAt`. **Leave null: not approved**                                                          |
| `LatLng`           | From `takemyhelp_maps_host`; (0, 0) counts as invalid                                                                                       |

### What the screen shows

The first rule that applies wins.

| `TrackingPhase`      | When                                                         |
| -------------------- | ------------------------------------------------------------ |
| `ended`              | Stage is completed or cancelled; updates stop                |
| `arrived`            | Stage is arrived                                             |
| `failed`             | Stream error or early close, or nothing within `loadTimeout` |
| `networkLost`        | Connection offline or reconnecting                           |
| `helperOffline`      | `helperSharing` is false, or the position is over 5 min old  |
| `waitingForLocation` | No position yet                                              |
| `stale`              | Position 60 s to 5 min old                                   |
| `live`               | Position under 60 s old                                      |
| `loading`            | No snapshot yet                                              |

**Without a position, an assigned visit reads "… is assigned. We'll show them on the map when their location
arrives."** That is **not approved functionality**. The message must be corrected in the package before any customer-facing
integration (decision D2 covers the new wording).

`TrackingController` and `TrackingViewState` expose the same rules without the screen. `TrackingMapBuilder`,
`TrackingMapData`, `TrackingMapDriver` and `googleTrackingMap` exist for replacing the map.

## 6. Proposed endpoint

**Proposal only. It does not exist.** `GET /api/v1/bookings/{id}/tracking`, following the app's booking routes,
which `SecurityRules` already limits to customers. It returns the usual envelope:

```json
{
  "success": true,
  "data": {
    "assignmentId": "string",
    "status": "ASSIGNED",
    "home": { "latitude": 19.03, "longitude": 73.02 },
    "addressLabel": "Home",
    "helper": { "firstName": "Asha", "rating": 4.8, "serviceName": "Cleaning" }
  },
  "timestamp": "2026-01-01T10:00:00Z"
}
```

It deliberately has **no position and no route**. Adding them is a separate change that needs sections 1 and 2
first.

- `status`: `ASSIGNED`, `ARRIVED`, `IN_PROGRESS`, `COMPLETED` or `CANCELLED`. `addressLabel`, `rating` and
  `serviceName` are optional.
- Only the booking's own customer. Anyone else gets `404 NOT_FOUND`, as `GET /bookings/{id}` does.
- A booking with no helper or no coordinates is refused. `409 INVALID_STATE`, an existing code, is suggested.
- First name only. The phone number stays in booking details.
- `home` is the booking's stored latitude and longitude, which can be null.
- The app also needs to know which bookings are trackable, so it can hide the entry.

## 7. App changes (not applied to the app)

Compiled and tested only in a throwaway copy.

### 7.1 Dependency

After the package has been pushed:

```yaml
dependencies:
  takemyhelp_tracking:
    git:
      url: https://github.com/Prathmeshdalavi/TakeMyHelp-Map.git
      path: flutter/takemyhelp_tracking
      ref: <full commit id>
```

The app's existing `takemyhelp_maps_host` override covers this package too. For a local checkout:

```yaml
dependency_overrides:
  takemyhelp_tracking:
    path: D:/Takemyhelp-Map/flutter/takemyhelp_tracking
```

### 7.2 Maps key

`integration/milestone-4` already has `MAPS_ANDROID_KEY`, `MAPS_IOS_KEY` and build checks that run when
`MAPS_ENABLED` is `true` (its `docs/maps-integration-setup.md`). The key must be restricted to
`com.takemyhelp.customer` with the SHA-1 of each signing certificate.

### 7.3 `lib/features/tracking/booking_tracking_source.dart`

It asks every 10 s, pauses off screen, and stops when the visit ends. No connection and server errors back off to
1 minute. `RATE_LIMITED` waits 30 s, doubling to 5 minutes, and returning to the app does not shorten it. The
app's `Backend` does not pass on a `Retry-After` header, so none is read.

```dart
import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

import '../../core/errors/app_exception.dart';

/// Polls the server for one booking while the app is on screen.
///
/// It reads no helper position and no route: showing a worker's location to a
/// customer is not approved. The response is the one proposed in the
/// integration guide; no server sends it yet.
class BookingTrackingSource implements TrackingSource {
  BookingTrackingSource(
    this._fetch, {
    this.interval = const Duration(seconds: 10),
  }) {
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _hidden = true;
        _next?.cancel();
      },
      onShow: () {
        _hidden = false;
        unawaited(_poll());
      },
    );
  }

  /// The app's own authenticated GET of this booking's tracking.
  final Future<Object?> Function() _fetch;
  final Duration interval;

  late final AppLifecycleListener _lifecycle;
  StreamController<TrackingUpdate>? _out;
  StreamController<TrackingUpdate>? _asking;
  Timer? _next;

  /// Running while the server has asked for fewer requests. Nothing, not even
  /// coming back to the app, asks before it ends.
  Timer? _held;
  int _misses = 0;
  bool _hidden = false;

  @override
  Stream<TrackingUpdate> watch() {
    _end();
    final out = StreamController<TrackingUpdate>();
    out.onListen = () => unawaited(_poll());
    out.onCancel = () {
      if (identical(_out, out)) _next?.cancel();
    };
    _out = out;
    return out.stream;
  }

  @override
  Future<void> retry() async {}

  @override
  void dispose() {
    _lifecycle.dispose();
    _held?.cancel();
    _end();
  }

  void _end() {
    _next?.cancel();
    unawaited(_out?.close());
    _out = null;
  }

  /// [first], doubled for each failure in a row, but no more than [most].
  Duration _backOff(Duration first, Duration most) {
    final wait = first * pow(2, min(_misses++, 6)).toInt();
    return wait > most ? most : wait;
  }

  Future<void> _poll() async {
    _next?.cancel();
    final out = _out;
    // One request at a time for each stream.
    if (out == null || !out.hasListener || _hidden) return;
    if ((_held?.isActive ?? false) || identical(_asking, out)) return;
    _asking = out;
    Duration? wait = interval;
    var limited = false;
    try {
      final data = await _fetch();
      if (!identical(_out, out) || out.isClosed) return;
      final snapshot = snapshotFrom(data! as Map<String, dynamic>);
      _misses = 0;
      out.add(TrackingUpdate(TrackingConnection.live, snapshot));
      if (snapshot.stage == TrackingStage.completed ||
          snapshot.stage == TrackingStage.cancelled) {
        wait = null;
      }
    } catch (error) {
      if (!identical(_out, out) || out.isClosed) return;
      // A lost link or a busy server is not a failure: say so and ask later.
      switch (error is AppException ? error.code : null) {
        case 'NETWORK_ERROR':
          out.add(const TrackingUpdate(TrackingConnection.offline));
          wait = _backOff(interval, const Duration(minutes: 1));
        case 'INTERNAL_ERROR':
          out.add(const TrackingUpdate(TrackingConnection.reconnecting));
          wait = _backOff(interval, const Duration(minutes: 1));
        case 'RATE_LIMITED':
          out.add(const TrackingUpdate(TrackingConnection.reconnecting));
          wait = _backOff(
            const Duration(seconds: 30),
            const Duration(minutes: 5),
          );
          limited = true;
        default:
          wait = null;
          out.addError(error);
      }
    } finally {
      if (identical(_asking, out)) _asking = null;
    }
    if (wait == null || !identical(_out, out)) return;
    if (limited) {
      _held = Timer(wait, () => unawaited(_poll()));
    } else if (!_hidden) {
      _next = Timer(wait, () => unawaited(_poll()));
    }
  }
}

/// Reads one response. Any position or route in it is ignored.
TrackingSnapshot snapshotFrom(Map<String, dynamic> json) {
  double number(Object? value) => (value! as num).toDouble();
  final home = json['home'] as Map<String, dynamic>;
  final helper = json['helper'] as Map<String, dynamic>;
  return TrackingSnapshot(
    assignmentId: json['assignmentId'] as String,
    stage: switch (json['status']) {
      'ASSIGNED' => TrackingStage.assigned,
      'ARRIVED' || 'IN_PROGRESS' => TrackingStage.arrived,
      'COMPLETED' => TrackingStage.completed,
      'CANCELLED' => TrackingStage.cancelled,
      final other => throw FormatException('Not trackable: $other'),
    },
    home: LatLng(number(home['latitude']), number(home['longitude'])),
    addressLabel: json['addressLabel'] as String?,
    helper: HelperSummary(
      firstName: helper['firstName'] as String,
      rating: (helper['rating'] as num?)?.toDouble(),
      serviceName: helper['serviceName'] as String?,
    ),
    fix: null,
  );
}
```

### 7.4 `lib/features/tracking/tracking_page.dart`

Switched off by `customerTrackingApproved`. Without approval, a server or `MAPS_ENABLED` it shows "Tracking isn't
available". The customer's own position comes from `currentLocationProvider`, so the app's 500 m limit applies.
That provider gives one error code for every cause, so its messages are matched; a distinct code per cause would be
sturdier. A too-rough reading shows the screen's general "unavailable" message, not "allow precise location".
`onCallHelper` is left out: the app's Call action says "coming soon".

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

import '../../app/router/routes.dart';
import '../../core/errors/app_exception.dart';
import '../../core/location/location_service.dart';
import '../../core/maps/maps_config.dart';
import '../../core/network/backend.dart';
import 'booking_tracking_source.dart';

/// Stays false until product and legal approve customer tracking.
const customerTrackingApproved = false;

/// The tracking screen for one booking. Give it a key of the booking id.
class TrackingPage extends ConsumerStatefulWidget {
  const TrackingPage({
    super.key,
    required this.bookingId,
    this.enabled = customerTrackingApproved && MapsConfig.enabled,
    this.mapBuilder = googleTrackingMap,
  });

  final String bookingId;
  final bool enabled;

  /// Replaced in tests, which have no native map.
  final TrackingMapBuilder mapBuilder;

  @override
  ConsumerState<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends ConsumerState<TrackingPage> {
  // Made once. A new source in build() would restart tracking on each rebuild.
  // Null without a server, or while tracking is switched off.
  BookingTrackingSource? _source;

  @override
  void initState() {
    super.initState();
    final backend = ref.read(backendProvider);
    if (!widget.enabled || backend == null) return;
    _source = BookingTrackingSource(
      () => backend.get('/bookings/${widget.bookingId}/tracking'),
    );
  }

  @override
  void dispose() {
    _source?.dispose();
    super.dispose();
  }

  void _leave() => context.canPop() ? context.pop() : context.go(Routes.home);

  @override
  Widget build(BuildContext context) {
    final source = _source;
    if (source == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text("Tracking isn't available")),
      );
    }
    return Scaffold(
      body: TrackingScreen(
        source: source,
        mapBuilder: widget.mapBuilder,
        onBack: _leave,
        onViewBooking: _leave,
        onHelp: () => context.push(Routes.help),
        // The customer's own position, read the way the rest of the app does.
        locate: () => myPosition(ref.read(currentLocationProvider)),
        onOpenSettings: Geolocator.openAppSettings,
        onOpenLocationSettings: Geolocator.openLocationSettings,
      ),
    );
  }
}

/// The app's location reading, with its failure told apart for the screen.
///
/// The app gives one error code for every reason, so the words are matched. A
/// test runs the app's real reader, to catch any change of them.
Future<LatLng> myPosition(Future<GeoPoint> Function() read) async {
  try {
    final at = await read();
    return LatLng(at.latitude, at.longitude);
  } on AppException catch (e) {
    throw TrackingLocationException(
      e.message.startsWith('Turn on location')
          ? TrackingLocationProblem.serviceOff
          : e.message.startsWith('Location is blocked')
          ? TrackingLocationProblem.blocked
          : e.message.startsWith('Location permission')
          ? TrackingLocationProblem.denied
          : TrackingLocationProblem.unavailable,
    );
  }
}
```

### 7.5 Route

The app's screen route is singular (`/booking/:id`), unlike the server's `/bookings/{id}`. In `routes.dart`:

```dart
static const tracking = '/booking/:id/tracking';
static String bookingTracking(String id) => '/booking/$id/tracking';
```

In `app_router.dart`, importing `package:flutter/foundation.dart` (for `ValueKey`) and the page:

```dart
GoRoute(
  path: Routes.tracking,
  builder: (context, state) {
    final id = state.pathParameters['id']!;
    return TrackingPage(key: ValueKey(id), bookingId: id);
  },
),
```

### 7.6 Stop the booking screen polling underneath

`booking_detail_screen.dart` reloads every 10 s, even under another page, which would double the requests. In
`initState`:

```dart
_poll = Timer.periodic(const Duration(seconds: 10), (_) {
  // Not while another page covers this one; tracking asks for itself.
  if (TickerMode.valuesOf(context).enabled) reload();
});
```

Dialogs and sheets do not stop it. This applies to any full page over booking details. On return it can be up to
10 s before the details refresh.

### 7.7 Entry point

**Do not add one until tracking is approved.** When it is: offer it only for an `ASSIGNED` or `ARRIVED` booking
with coordinates, with a server and `MapsConfig.enabled`. `instant_map.dart` is painted artwork and stays.

## 8. Tests

In `test/tracking/`, using the app's own `server_double.dart` and `MemoryTokens`: 11 tests.

`tracking_answers.dart`:

```dart
/// A response of the proposed endpoint. No server sends this yet.
Map<String, dynamic> answer({String status = 'ASSIGNED'}) => {
  'assignmentId': 'a1',
  'status': status,
  'home': {'latitude': 19.03, 'longitude': 73.02},
  'helper': {'firstName': 'Asha', 'rating': 4.8},
};
```

`booking_tracking_source_test.dart`:

```dart
import 'package:customer_app/core/network/backend.dart';
import 'package:customer_app/features/tracking/booking_tracking_source.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

import '../live_support.dart';
import '../server_double.dart';
import 'tracking_answers.dart';

void main() {
  test('a position and a route from the server are ignored', () {
    final snapshot = snapshotFrom({
      ...answer(),
      'position': {'latitude': 19.04, 'longitude': 73.03},
      'route': {'path': <Object>[]},
    });
    expect(snapshot.fix, isNull);
    expect(snapshot.route, isNull);
    expect(snapshot.stage, TrackingStage.assigned);
  });

  /// A source over the app's real [Backend], with a stand-in server.
  (BookingTrackingSource, FakeServer) start(Object? data) {
    final server = FakeServer({'GET /t': (200, data)});
    final dio = Dio(BaseOptions(baseUrl: 'http://server'))
      ..httpClientAdapter = server;
    final backend = Backend(dio, MemoryTokens());
    final source = BookingTrackingSource(() => backend.get('/t'));
    return (source, server);
  }

  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump(const Duration(milliseconds: 10));
  }

  void move(WidgetTester tester, AppLifecycleState state) =>
      tester.binding.handleAppLifecycleStateChanged(state);

  void hide(WidgetTester tester) {
    move(tester, AppLifecycleState.inactive);
    move(tester, AppLifecycleState.hidden);
  }

  void show(WidgetTester tester) {
    move(tester, AppLifecycleState.inactive);
    move(tester, AppLifecycleState.resumed);
  }

  testWidgets('a busy server is asked less and less often', (tester) async {
    final (source, server) = start(answer());
    server.answers['GET /t'] = (429, {'code': 'RATE_LIMITED', 'message': 'no'});
    final seen = <TrackingConnection>[];
    final errors = <Object>[];
    source.watch().listen((u) => seen.add(u.connection), onError: errors.add);
    await wait(tester, 1);
    expect(server.calls.length, 1);
    expect(seen.last, TrackingConnection.reconnecting);

    // Coming back to the app does not cut the wait short.
    hide(tester);
    show(tester);
    await wait(tester, 28);
    expect(server.calls.length, 1);
    await wait(tester, 3);
    expect(server.calls.length, 2);
    await wait(tester, 55);
    expect(server.calls.length, 2);
    await wait(tester, 10);
    expect(server.calls.length, 3);
    expect(errors, isEmpty);

    server.answers['GET /t'] = (200, answer());
    await wait(tester, 125);
    final calls = server.calls.length;
    expect(seen.last, TrackingConnection.live);
    await wait(tester, 11);
    expect(server.calls.length, calls + 1);
    source.dispose();
  });

  testWidgets('pauses off screen and stops when the visit ends', (
    tester,
  ) async {
    final (source, server) = start(answer());
    final seen = <TrackingConnection>[];
    source.watch().listen((u) => seen.add(u.connection));
    await wait(tester, 1);
    server.answers['GET /t'] = (0, null);
    await wait(tester, 11);
    expect(seen.last, TrackingConnection.offline);

    hide(tester);
    final calls = server.calls.length;
    await wait(tester, 90);
    expect(server.calls.length, calls);
    server.answers['GET /t'] = (200, answer(status: 'COMPLETED'));
    show(tester);
    await wait(tester, 1);
    expect(server.calls.length, calls + 1);
    await wait(tester, 90);
    expect(server.calls.length, calls + 1);
    source.dispose();
  });

  testWidgets('a refusal is a failure, and a new watch tries again', (
    tester,
  ) async {
    final (source, server) = start(answer());
    server.answers['GET /t'] = (404, {'code': 'NOT_FOUND', 'message': 'no'});
    final errors = <Object>[];
    source.watch().listen((_) {}, onError: errors.add);
    await wait(tester, 30);
    expect((server.calls.length, errors.length), (1, 1));
    await source.retry();
    source.watch().listen((_) {}, onError: errors.add);
    await wait(tester, 1);
    expect((server.calls.length, errors.length), (2, 2));
    source.dispose();
  });
}
```

`tracking_page_test.dart`:

```dart
import 'package:customer_app/app/router/app_router.dart';
import 'package:customer_app/app/router/routes.dart';
import 'package:customer_app/core/network/backend.dart';
import 'package:customer_app/features/booking/presentation/booking_detail_screen.dart';
import 'package:customer_app/features/tracking/tracking_page.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../live_support.dart';
import '../server_double.dart';
import 'tracking_answers.dart';

Backend backendOver(FakeServer server) => Backend(
  Dio(BaseOptions(baseUrl: 'http://server'))..httpClientAdapter = server,
  MemoryTokens(),
);

Future<void> wait(WidgetTester tester, int seconds) async {
  for (var i = 0; i < seconds; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
  await tester.pump(const Duration(milliseconds: 10));
}

void main() {
  testWidgets('the route shows no tracking while it is not approved', (
    tester,
  ) async {
    final router = buildRouter(initialLocation: Routes.bookingTracking('b1'));
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    await wait(tester, 1);
    expect(find.text("Tracking isn't available"), findsOneWidget);
  });

  testWidgets('switched on without a server, it does not crash', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: TrackingPage(bookingId: 'b1', enabled: true)),
      ),
    );
    expect(find.text("Tracking isn't available"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switched on, it asks the booking for its status', (
    tester,
  ) async {
    final server = FakeServer({'GET /bookings/b1/tracking': (200, answer())});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [backendProvider.overrideWithValue(backendOver(server))],
        child: MaterialApp(
          home: TrackingPage(
            bookingId: 'b1',
            enabled: true,
            mapBuilder: (_, _, _) => const SizedBox.expand(),
          ),
        ),
      ),
    );
    await wait(tester, 2);
    expect(server.calls, ['GET /bookings/b1/tracking']);
    expect(find.text('Asha is assigned'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('booking details stops polling under another page', (
    tester,
  ) async {
    final server = FakeServer({
      'GET /bookings/b1': (404, {'code': 'NOT_FOUND', 'message': 'no'}),
    });
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [backendProvider.overrideWithValue(backendOver(server))],
        child: MaterialApp(
          navigatorKey: navigator,
          home: const BookingDetailScreen(bookingId: 'b1'),
        ),
      ),
    );
    await wait(tester, 11);
    var calls = server.calls.length;
    expect(calls, greaterThanOrEqualTo(2));

    // A dialog leaves the screen in view, so it keeps asking.
    showDialog<void>(
      context: navigator.currentContext!,
      builder: (_) => const AlertDialog(),
    );
    await wait(tester, 11);
    expect(server.calls.length, greaterThan(calls));
    navigator.currentState!.pop();
    await wait(tester, 1);

    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold()),
    );
    await wait(tester, 2);
    calls = server.calls.length;
    await wait(tester, 40);
    expect(server.calls.length, calls);

    navigator.currentState!.pop();
    await wait(tester, 12);
    expect(server.calls.length, greaterThan(calls));
    await tester.pumpWidget(const SizedBox());
  });
}
```

`location_mapping_test.dart`:

```dart
import 'package:customer_app/core/location/location_service.dart';
import 'package:customer_app/features/tracking/tracking_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

/// Runs the app's real location reader against a stand-in for the phone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter.baseflow.com/geolocator');

  Future<Object?> read({
    bool on = true,
    int permission = 2, // while in use
    double accuracy = 20,
  }) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (call) async => switch (call.method) {
            'isLocationServiceEnabled' => on,
            'checkPermission' || 'requestPermission' => permission,
            'getCurrentPosition' => {
              'latitude': 19.03,
              'longitude': 73.02,
              'accuracy': accuracy,
              'timestamp': 0,
            },
            _ => null,
          },
        );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    try {
      return await myPosition(container.read(currentLocationProvider));
    } on TrackingLocationException catch (e) {
      return e.problem;
    }
  }

  test('a good reading', () async {
    final at = await read();
    expect(at, isA<LatLng>());
    expect((at! as LatLng).latitude, 19.03);
  });

  test('each way of failing is told apart', () async {
    expect(await read(on: false), TrackingLocationProblem.serviceOff);
    expect(await read(permission: 0), TrackingLocationProblem.denied);
    expect(await read(permission: 1), TrackingLocationProblem.blocked);
  });

  test("the app's 500 m limit applies", () async {
    expect(await read(accuracy: 500), isA<LatLng>());
    expect(await read(accuracy: 501), TrackingLocationProblem.unavailable);
  });
}
```

## 9. What has and has not been tested

| Level                                      | What                                                                                                                                                                                                                |
| ------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Run on a real phone                        | The package's example app with mock data and a real map, on one moto g06 (Android 15), see [the report](tracking-phase6-test-report.md). The release build and more landscape states were checked after that report |
| Automated, with simulated server and phone | Polling, backoff, pause and stop; page with and without a server; request path; location failures and accuracy limit; booking-screen polling pause; route showing "not available"                                   |
| Compiled only                              | The additions inside a debug APK of the app (analyze clean, 120 tests passed, 2 skipped)                                                                                                                            |
| Never run                                  | Against any real server; on a phone inside the customer app; with a native map inside the app; the entry button; the Git dependency; iOS; a release build of the app with tracking; CI                              |

## 10. Known limitations

| Limitation                                                          | Effect                                                                 |
| ------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| A failed first load leaves the sheet's placeholders shimmering      | Looks as if it is still loading                                        |
| The waiting message promises a map location                         | Not approved; must be corrected before any customer-facing integration |
| Map land looks darker than the mock-up at some zooms; cause unknown | Cosmetic                                                               |
| Re-framing after moving the sheet took 2 to 7 s in debug builds     | Release builds: within 0.8 s                                           |
| Screen text is English only                                         | No translations                                                        |
| The screen uses `#FF6200`; the app uses `#EA580C`                   | Pass `theme` if they should match                                      |
| A helper removed from a booking while tracking                      | Shows a failure; the customer goes back                                |

## 11. Decisions requiring approval

| #   | Decision                                                                           | Assumed here                            |
| --- | ---------------------------------------------------------------------------------- | --------------------------------------- |
| D1  | May a customer see a worker's live position at all?                                | **Not approved**                        |
| D2  | If not: build a status-and-home map, or wait? What should the waiting message say? | Wait                                    |
| D3  | Disclosure and policy wording, consent record and withdrawal effects               | Section 2 is a draft                    |
| D4  | When sharing may run, including during a visit while offline                       | Only while travelling and online        |
| D5  | What sets "on the way"                                                             | No such status; never sent              |
| D6  | Who computes routes and arrival time                                               | Not built                               |
| D7  | Endpoint path, and `Backend` rather than `MapsHostApi`                             | As in sections 3 and 6                  |
| D8  | Target branch and timing relative to PR #6                                         | A branch from `integration/milestone-4` |
| D9  | Polling: 10 s, with the backoff above                                              | As coded                                |
| D10 | Screen colour                                                                      | `#FF6200`                               |
| D11 | The booking-screen polling change                                                  | Proposed in 7.6                         |

## 12. Checks before any release

- [ ] The waiting message "We'll show them on the map when their location arrives" corrected.
- [ ] Sections 1 and 2 approved and built, if any location is shared.
- [ ] Endpoint tests: another customer's booking, finished, without coordinates, rate limited.
- [ ] A real booking end to end with a worker phone and a customer phone.
- [ ] Network lost and recovered; app backgrounded and resumed.
- [ ] Location off, refused, blocked and approximate.
- [ ] iOS, and Android phones and versions other than the one tested.
- [ ] Signed release build with street names drawn under the production key.
- [ ] Font, text size and landscape inside the app.
- [ ] CI green on the pushed commit.
