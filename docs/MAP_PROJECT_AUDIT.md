# Map project audit (Phase 0)

Date: 2026-12-26. Scope: the independent maps repository `D:\Takemyhelp-Map`. The main application
(`D:\TakeMyHelp`) was read for context and not modified.

## 1. Summary

- This is not a greenfield project. A standalone React and Flutter maps repository already exists, and its
  checks pass.
- A customer **tracking experience does not exist as a usable screen**. Parts of one are in unpublished code.
- The customer app is **Flutter**. A React tracking screen cannot be imported into it (section 6, risk 1).
- **No backend endpoint gives a customer a helper's live position**, and the worker app sends none. Tracking
  can only be mocked for now.

## 2. Project state

| Item                    | Finding                                                                                         |
| ----------------------- | ----------------------------------------------------------------------------------------------- |
| Repository              | `D:\Takemyhelp-Map`, remote `github.com/Prathmeshdalavi/TakeMyHelp-Map`                         |
| Branch                  | `feature/maps-platform-upgrade`, 15 commits ahead of `origin/main`, 0 behind                    |
| Head                    | `59e55ff ci: compare with the main app branch that holds the current contract`                  |
| Working tree            | Clean before these two documents                                                                |
| Main app, for reference | `feature/location-intelligence` at `63fbd7a`, clean                                             |
| Monorepo                | pnpm workspace (`apps/*`, `packages/*`), Turbo, packageManager `pnpm@10.34.10`                  |
| Web stack               | React ^18.3.1, TypeScript ^5.6, Vite ^8.4.5, Module Federation                                  |
| Map libraries           | `@vis.gl/react-google-maps` ^1.10.2, `@googlemaps/markerclusterer`, `@tanstack/react-query`     |
| Tooling here            | Node 24.19.0, corepack 0.35.0; `pnpm` is not on PATH (checks were run from `node_modules/.bin`) |

### Layout

| Path                      | Contents                                                                                                                                                           |
| ------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `apps/web`                | Published remote (`LocationPicker`, `ZoneMap`, `manifest`) and an unpublished full-screen experience                                                               |
| `apps/playground`         | Design gallery with sample data over a drawn backdrop                                                                                                              |
| `packages/`               | `geo-utils`, `map-types`, `map-config`, `map-utils`, `api-client`, `location-engine`, `places-engine`, `routing-engine`; `map-core` and `map-components` are empty |
| `flutter/takemyhelp_maps` | Location picker, map view, markers, camera, serviceability                                                                                                         |
| `integrations/flutter`    | Earlier core, customer and worker kits                                                                                                                             |
| `docs/`                   | Architecture, Google Maps, security, Flutter, integration notes                                                                                                    |

### Configuration

- `apps/web/.env.local` exists (gitignored) with a value for both `VITE_GOOGLE_MAPS_BROWSER_KEY` and
  `VITE_GOOGLE_MAPS_MAP_ID`. Values were not printed. Whether Google accepts them, and how the key is
  restricted, is **not verified**.
- Builds refuse empty, placeholder, demo or malformed values, and any other `VITE_` variable
  (`apps/web/tooling/env.ts`).
- The server key belongs to the backend, never to this repository.

## 3. What exists

| Capability                                   | Where                                             | State                                         |
| -------------------------------------------- | ------------------------------------------------- | --------------------------------------------- |
| Map canvas, controls, zoom, locate, map type | `apps/web/src/features/map/`                      | Exists                                        |
| Destination marker, worker pins, clustering  | `LocationMarker`, `WorkerMarker`, `MarkerCluster` | Exists                                        |
| Route polyline with white casing             | `MapOverlays.tsx`                                 | Exists, unpublished                           |
| Tracking layer (helper, destination, route)  | `TrackingLayer.tsx`, `useTrackingRoute.ts`        | Basic, unpublished                            |
| Bottom sheet (peek, half, full) / side panel | `components/ui.tsx`                               | Exists, swipe on handle only                  |
| Distance and ETA strip                       | `features/place/ContextBar.tsx`                   | Basic                                         |
| Loading, error, empty states, error boundary | `components/ui.tsx`, `host/MapShell.tsx`          | Exists                                        |
| Rejected-key handling                        | `host/MapShell.tsx`                               | Exists                                        |
| Permission denied, timeout, unavailable GPS  | `packages/location-engine`                        | Typed errors and messages; no designed screen |
| Reduced-motion support, scoped CSS           | `styles/maps.css`                                 | Exists                                        |

"Unpublished" means it is part of `federation/TakemyhelpMaps.tsx`, which the remote build does not expose.

## 4. What is missing

- A tracking screen: helper information, ETA card, tracking bottom sheet. When `tracking` is set,
  `MapsExperience.tsx` removes the bottom sheet altogether.
- A mock data layer and a tracking data source interface.
- Smooth marker movement and heading. The marker jumps to each new position.
- Network-disconnected and stale-location states (no code found for either).
- Arrived, cancelled and reconnecting states.
- Tests for `TrackingLayer`, `useTrackingRoute`, `MapCamera` and the bottom sheet's gestures.
- A Flutter tracking screen. The Flutter package has no routes or ETA.
- A custom map style (no style configuration is in the repository).

## 5. What needs improvement

1. **Camera fights the user.** `TrackingLayer` calls `fitBounds` whenever the position or route changes, so a
   pan or zoom is undone on the next update. It needs a follow mode that pauses on gesture, with a re-centre
   button.
2. **Camera padding is fixed** (90/150/50/50) and ignores the sheet's height.
3. **Brand colour differs everywhere.**

   | Place                            | Accent                                           |
   | -------------------------------- | ------------------------------------------------ |
   | Requested brand                  | `#FF6200`                                        |
   | Maps module                      | `#ff7900` (also hard-coded in `MapOverlays.tsx`) |
   | Customer app                     | `#EA580C`, `#FF9F45`                             |
   | Website                          | `#f26a1b`, `#c2500a`                             |
   | Worker app and admin dashboard   | lavender `#8064C8`, `#6c4fb8`                    |
   | Main app `docs/design-tokens.md` | lavender                                         |

4. **Contrast.** White text on `#FF6200` is about 3.0:1, below the 4.5:1 needed for body text. `#111111` on
   `#FF6200` is about 6.3:1.
5. **Font.** The module uses the system font stack.
6. **README is out of step:** it says routes, ETA and live tracking are not built, while unpublished parts exist.

## 6. Technical risks

| #   | Risk                                                                          | Effect                                                                        | Handling                                                                  |
| --- | ----------------------------------------------------------------------------- | ----------------------------------------------------------------------------- | ------------------------------------------------------------------------- |
| 1   | Customer app is Flutter; this UI is React                                     | The screen cannot be imported; it must be ported or shown in a WebView        | Decide before Phase 1. Keep the data contract and tokens platform-neutral |
| 2   | Contract v1 allows only listed read-only paths, none for tracking             | Real data needs a backend endpoint, a contract version 2 and main app changes | Out of scope now; document in Phase 7                                     |
| 3   | Worker app sends no location; the backend's route result may be simulated     | No real live data exists                                                      | Mock, clearly labelled                                                    |
| 4   | `routing-engine` calls Routes API from the browser with the browser key       | Against the module's own rule; billable and exposed                           | Do not ship it. Mock routes now; a backend proxy later                    |
| 5   | Advanced Markers need a Map ID, and a Map ID disables in-code JSON styles     | Custom styling must be done in Google Cloud                                   | Needs the owner's console access                                          |
| 6   | Dashboard sends `Referrer-Policy: no-referrer` by default                     | A referrer-restricted key is refused there                                    | Documented in `docs/security/csp-for-host.md`                             |
| 7   | Map rendering has not been verified with a real key                           | Markers, routes and styling may behave differently from tests                 | First task of Phase 2                                                     |
| 8   | C: drive is nearly full; Flutter SDK, pub cache, Gradle and Docker live there | Flutter or Docker work grows C:                                               | Ask before running them                                                   |
| 9   | Live movement can re-render the whole map                                     | Jank and battery use on phones                                                | Move the marker imperatively; keep positions out of React state           |

## 7. Checks run on 2026-12-26

`TEMP` and `TMP` were pointed at `D:\Helper_App\.devtmp`.

| Check                    | Command                                                                              | Result                                       |
| ------------------------ | ------------------------------------------------------------------------------------ | -------------------------------------------- |
| Lint                     | `eslint .`                                                                           | Exit 0, no output                            |
| Format                   | `prettier --check .`                                                                 | "All matched files use Prettier code style!" |
| Typecheck                | `tsc --noEmit` for `apps/web` (both configs), `apps/playground`, all packages        | All exit 0                                   |
| Unit and component tests | `vitest run` in `apps/web`                                                           | 17 files, 194 tests passed                   |
| Dashboard integration    | `vitest run --config integration/vitest.config.ts` with `HOST_APP_DIR=D:\TakeMyHelp` | 1 file, 13 tests passed                      |
| Remote build             | `vite build --outDir D:/Helper_App/.devtmp/map-audit-dist`, CI placeholder settings  | Exit 0                                       |

The build was run through `vite` directly, so `scripts/verify-dist.mjs` did not run.

**Not run:** Flutter analyze and tests (would write to C:), Docker image checks (would grow C:), loading a real
Google map, responsive checks in a browser, device tests.

## 8. Recommended architecture

> **Withdrawn (2026-12-26).** The owner chose Flutter from the start. See
> [flutter/tracking-architecture.md](flutter/tracking-architecture.md). Sections 8 and 9 are kept as a record.

```
apps/tracking/                 new standalone app; the published remote is left as it is
  src/data/TrackingSource.ts   interface: subscribe(listener) -> unsubscribe
  src/data/mock/               scripted route, movement, connection faults
  src/state/                   snapshot to view state (live, stale, offline, arrived)
  src/map/                     marker animation, route line, follow camera
  src/ui/                      ETA card, sheet, helper card, state screens
  src/theme/tokens.css         brand tokens in one place
```

Proposed snapshot (to be finalised in Phase 1):

```ts
interface TrackingSnapshot {
  connection: 'connecting' | 'live' | 'reconnecting' | 'offline';
  job: 'on-the-way' | 'arrived' | 'cancelled';
  destination: { lat: number; lng: number };
  helper: {
    firstName: string;
    rating?: number;
    position?: { lat: number; lng: number };
    headingDeg?: number;
    recordedAt?: string;
  };
  route?: {
    path: { lat: number; lng: number }[];
    remainingMeters: number;
    remainingSeconds: number;
  };
}
```

Screens receive snapshots only, so a real API source can replace the mock without changing them.

## 9. Dependencies

None are needed for Phases 1 to 4: React, `@vis.gl/react-google-maps`, the Google Maps types, Vitest, Testing
Library and `playwright-core` are already present. Places API is not needed for tracking. Routes API is not
needed while data is mocked.
