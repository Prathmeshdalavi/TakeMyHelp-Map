# Google Maps Platform usage

Only these APIs/SDKs are used. Adding another needs approval.

| API                  | Where                                      | Used for                                                                                                           |
| -------------------- | ------------------------------------------ | ------------------------------------------------------------------------------------------------------------------ |
| Maps JavaScript API  | `apps/web` via `@vis.gl/react-google-maps` | Map, camera, AdvancedMarkers, clustering, polylines, circles, polygons, map types                                  |
| Places API (New)     | `packages/places-engine`                   | `AutocompleteSuggestion`, `Place.fetchFields`, `Place.searchNearby`                                                |
| Geocoding API        | `packages/location-engine`                 | Reverse geocoding (pin, click, GPS); forward geocoding only as a fallback when Enter is pressed with no suggestion |
| Routes API           | `packages/routing-engine`                  | `computeRoutes` with alternatives, ETA, encoded polyline                                                           |
| Maps SDK for Flutter | `flutter/takemyhelp_maps`                  | Native map in customer and worker apps                                                                             |

## Cost controls

- Autocomplete: 250 ms debounce, 3-character minimum, one **session token** per search, ended by the place-details call, request cancelled on every new keystroke.
- Place details and nearby search use **field masks** (`id, displayName, formattedAddress, location`).
- Geocoding is skipped when Places already returned a location.
- Routes: field mask, results cached by TanStack Query keyed on origin, destination and mode (rounded to ~1 m); live tracking rounds the expert position to ~110 m.
- Map libraries load on demand (`places`, `geocoding`, `marker`).
- Attribution is left untouched; results are not stored beyond the session.

## Cloud console setup

See [configuration.md](configuration.md). Only Maps JavaScript and the two mobile Maps SDKs are needed by what
ships today; Places, Geocoding and Routes are used by unpublished code and should not be enabled yet.
