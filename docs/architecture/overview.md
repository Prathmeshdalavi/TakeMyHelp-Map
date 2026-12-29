# Architecture overview

The Maps Module owns **mapping only**: rendering, location, places, directions and service-area overlays. The host application owns accounts, bookings, payments and workflows.

## Layers

| Layer                 | Location                                      | Responsibility                                                                                        |
| --------------------- | --------------------------------------------- | ----------------------------------------------------------------------------------------------------- |
| Micro-frontend (web)  | `apps/web`                                    | React 18 + Vite remote `maps`: `manifest`, `LocationPicker`, `ZoneMap` (see `docs/module-federation`) |
| Design sandbox        | `apps/playground`                             | Renders presentational components with clearly labelled sample data; loads no Google script           |
| Shared packages       | `packages/*`                                  | Framework-light logic, see below                                                                      |
| Flutter package       | `flutter/takemyhelp_maps`                     | Native map components on the host's `MapsHostApi` (see its README)                                    |
| Earlier Flutter layer | `integrations/flutter/{core,customer,worker}` | Superseded by the package above for the apps; kept for reference                                      |
| Backend contract      | `integrations/spring-boot/api-contracts`      | Consumer-side contract for the existing Spring Boot API                                               |

## Packages

| Package                      | Contents                                                                         |
| ---------------------------- | -------------------------------------------------------------------------------- |
| `map-types`                  | Shared types (`LatLng`, `SelectedPlace`, `RouteOption`, `ServiceZone`, ...)      |
| `map-config`                 | Radius rules (3 km default, 5 km max), map types, travel modes, brand tokens     |
| `geo-utils`                  | Coordinate validation, haversine, polyline decode, point-in-polygon, formatting  |
| `map-utils`                  | `MapsError`, safe JSON storage (session by default)                              |
| `location-engine`            | Geolocation promise + permission query, Geocoding service (forward and reverse)  |
| `places-engine`              | Places API (New): autocomplete with session tokens, place details, nearby search |
| `routing-engine`             | Routes API: compute routes, alternatives, parse polylines, ETA                   |
| `api-client`                 | Fetch client for `GET /api/v1/customers/me/nearby-experts`                       |
| `map-core`, `map-components` | Reserved. Map rendering currently lives in `apps/web` features                   |

## Web feature layout (`apps/web/src`)

```
host/         exposed to the admin dashboard
federation/   earlier full-screen entry (not exposed)
config/       environment validation
features/     map (engine, overlays, zones, events), search, nearby, directions, place
components/   Icon, ui primitives (sheet, states), LocationHeader (address chip + search)
hooks/        geolocation, debounce, media query, session search history
services/     experts display adapter
styles/       one prefixed, scoped stylesheet
```

## Decisions

- **State:** local React state plus TanStack Query. No Zustand yet; the state is small and owned by one orchestrator. Add it only when several features need to share state without prop drilling.
- **Styling:** one prefixed stylesheet scoped under `.tmh-root`, no global reset, so a federated module cannot leak or inherit styles. Tailwind was rejected for this reason.
- **Folder names:** the existing names (`apps/web`, `map-components`) are kept instead of renaming to `maps-remote` / `map-ui`, to avoid a breaking rename. Rename later with a single `git mv` if wanted.
- **Not implemented on purpose:** Redis, WebSocket, backend changes. `docs/redis` and `docs/websocket` describe future integration points only.

## Privacy

`nearby-experts` returns no coordinates, so **no worker marker is drawn**. `resolveExpertLocation` is the only way a marker can appear, and it must return coordinates the backend explicitly approved.

## Current integration

The admin dashboard loads only `manifest`, `LocationPicker` and `ZoneMap`. The props table below
describes the earlier full-screen experience, which is not exposed.

## Scope boundary

The module never owns bookings, authentication, service selection, worker management, payments or communication (call/chat/OTP). The host renders its own business UI and passes only mapping data in; the module reports mapping events out.

| In (props)                                                                         | Out (callbacks)                      |
| ---------------------------------------------------------------------------------- | ------------------------------------ |
| `initialLocation`, `defaultRadiusKm`, `maxRadiusKm`, `mapId`, `language`, `region` | `onLocationChange`                   |
| `serviceZones`, `selectedZoneId`                                                   | `onZoneSelect`                       |
| `resolveExpertLocation` (approved coordinates only), `mapExpert`                   | `onExpertSelect`                     |
| `tracking` (helper position + destination, map only)                               | `onRouteSelect`                      |
| `apiBaseUrl`, `getAuthToken`                                                       | `onMapEvent` (click, idle, map type) |
