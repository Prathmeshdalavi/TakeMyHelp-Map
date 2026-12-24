# Module Federation integration

The main application owns the contract: `docs/maps-api-contract.md` and
`admin-web/src/features/maps/` in `helper-app`. This remote implements **contract version 1**.

## Remote

| Item        | Value                                                                                    |
| ----------- | ---------------------------------------------------------------------------------------- |
| Remote name | `maps`                                                                                   |
| Entry file  | `remoteEntry.js` (`pnpm --filter @takemyhelp/maps-web build`, output in `apps/web/dist`) |
| Exposes     | `./manifest`, `./LocationPicker`, `./ZoneMap`                                            |
| Shared      | `react`, `react-dom` singletons, `^18.3.1`                                               |
| Dev URL     | `http://localhost:5174/remoteEntry.js`                                                   |

## Build settings (of the remote, not the host)

| Variable                       | Meaning                                                                  |
| ------------------------------ | ------------------------------------------------------------------------ |
| `VITE_GOOGLE_MAPS_BROWSER_KEY` | Web Admin key. Maps JavaScript API only, restricted by referrer          |
| `VITE_GOOGLE_MAPS_MAP_ID`      | Required for production builds. The dev server falls back to the demo ID |

## Host dependencies

The dashboard's Cities and zones page renders `LocationPicker` and `ZoneMap`. Deploying still needs:

- **Security policy.** The Google Maps origins are added by the host's `CSP_*` settings; see
  [csp-for-host.md](../security/csp-for-host.md) and the host's `docs/maps-integration-setup.md`.
- **Proxy and build setting.** Deploy the remote behind the host's `/maps-remote/` proxy and build the
  dashboard with `VITE_MAPS_REMOTE_URL=/maps-remote/remoteEntry.js`. Follow the order in
  [the deployment guide](../deployment/README.md).

## Behaviour

- **LocationPicker** is controlled by `value` / `onChange`. Selection: map click, marker drag, device
  location, or typed `latitude, longitude`. The service area of the point is read through
  `host.get('/admin/zones/lookup')`, falling back to `/zones/check`.
- **ZoneMap** draws `zones` (GeoJSON Polygon or MultiPolygon boundary, otherwise a circle; inactive zones
  in grey) and reports selection through `onSelectZone`. With `boundaryDraft` and
  `onBoundaryDraftChange` it also draws one outline: click to add a corner, drag to move, right click to
  remove, plus **Undo last point** and **Clear points**. The host saves; the remote writes nothing.
  A device position wider than 500 metres is not used by **LocationPicker**.
- **onError** codes added by the remote (all `status: 0`): `MAP_NOT_CONFIGURED`, `MAP_LOAD_FAILED`,
  `LOCATION_UNAVAILABLE`. Host API errors are passed through unchanged.

## Not available yet

Address search, autocomplete and address text need server-side Places/Geocoding endpoints and new
readable paths in the host contract. The browser does not call those Google services.

## Security boundary

No token, no `localStorage` / `sessionStorage`, no direct backend call. Only the `marker` library of
Maps JavaScript is loaded.
