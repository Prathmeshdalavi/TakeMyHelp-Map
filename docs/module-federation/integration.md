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

The remote is not visible in the dashboard until the host repository has done all of this. None of it
can be done from this repository.

- **A screen that uses `LocationPicker`.** The host has a `LocationField` wrapper, but no dashboard page
  renders it yet, so one has to be added to an actual screen.
- **A wrapper and a screen for `ZoneMap`.** The host has neither yet. Pass `boundaryGeoJson` in `zones`,
  otherwise drawn boundaries appear as circles.
- **Security policy.** The dashboard's Content-Security-Policy may need changes, which need the host
  owner's approval. See [csp-for-host.md](../security/csp-for-host.md) and the host's
  `docs/maps-integration-setup.md`.
- **Proxy and build setting.** Deploy the remote behind the host's `/maps-remote/` proxy and build the
  dashboard with `VITE_MAPS_REMOTE_URL=/maps-remote/remoteEntry.js`. Follow the order in
  [the deployment guide](../deployment/README.md).

## Behaviour

- **LocationPicker** is controlled by `value` / `onChange`. Selection: map click, marker drag, device
  location, or typed `latitude, longitude`. The service area of the point is read through
  `host.get('/admin/zones/lookup')`, falling back to `/zones/check`.
- **ZoneMap** draws `zones` (GeoJSON boundary, otherwise a circle; inactive zones in grey) and reports
  selection through `onSelectZone`. It is read-only because the contract has no editing callback.
- **onError** codes added by the remote (all `status: 0`): `MAP_NOT_CONFIGURED`, `MAP_LOAD_FAILED`,
  `LOCATION_UNAVAILABLE`. Host API errors are passed through unchanged.

## Not available yet

Address search, autocomplete and address text need server-side Places/Geocoding endpoints and new
readable paths in the host contract. The browser does not call those Google services.

## Security boundary

No token, no `localStorage` / `sessionStorage`, no direct backend call. Only the `marker` library of
Maps JavaScript is loaded.
