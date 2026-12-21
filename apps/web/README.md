# @takemyhelp/maps-web

The TakeMyHelp Maps micro-frontend: React 19 + TypeScript + Vite, Google Maps JavaScript API, Places API (New), Routes API, exposed to the main app through **Module Federation**.

## Run locally

```bash
cp apps/web/.env.example apps/web/.env.local   # then fill in your own browser key
pnpm install
pnpm --filter @takemyhelp/maps-web dev         # http://localhost:5174
pnpm --filter @takemyhelp/maps-web test
pnpm --filter @takemyhelp/maps-web build       # dist/remoteEntry.js
```

Without `VITE_GOOGLE_MAPS_BROWSER_KEY` the app shows a clear "key is missing" state instead of a map.

## Architecture

```
src/
  federation/TakemyhelpMaps.tsx   exposed entry: key check, error boundary, QueryClient, APIProvider
  features/
    MapsExperience.tsx            orchestrator (state + wiring only)
    map/        MapCanvas, MapControls, MapTypeSelector, LocationMarker, LocationPicker,
                WorkerMarker, MarkerCluster, MapOverlays (radius ring, route lines, camera)
    search/     SearchBar (autocomplete, recent searches, keyboard nav)
    nearby/     NearbyWorkersPanel, useNearbyExperts
    place/      PlaceDetailsCard
    directions/ DirectionsPanel, RouteSelector, useDirections
  components/   Icon, LoadingOverlay, ErrorState, EmptyState, ResponsiveBottomSheet, error boundary
  services/     places, geocoding, routes, experts (pure, unit-tested)
  hooks/        geolocation, debounce, media query, recent searches
  styles/maps.css   fully prefixed (`tmh-`) and scoped under `.tmh-root`
```

Pure logic lives in shared packages: `map-types`, `map-config`, `geo-utils`, `api-client`.

### Decisions

- **Plain scoped CSS instead of Tailwind.** A federated module must not leak or inherit global styles. Prefixed Tailwind would work but makes every class `tmh:...`; a single scoped stylesheet with design tokens is smaller and safer.
- **`@vis.gl/react-google-maps`** for the map, `@googlemaps/markerclusterer` for clustering, **TanStack Query** for caching and retries.
- **Routes API is called from the browser** with the restricted browser key and a field mask. Moving it behind the backend later only means changing `services/routes.ts`.
- **Autocomplete uses session tokens**, a 250 ms debounce and a 3-character minimum to control billing.

## Privacy rule for workers

`GET /api/v1/customers/me/nearby-experts` does not return coordinates, so **no worker marker is drawn**. Markers appear only if the host passes `resolveExpertLocation`, which must return coordinates the backend explicitly approved for display. The module never derives or guesses positions.

## Module Federation

Remote name `takemyhelp_maps`, file `remoteEntry.js`, exposes `./TakemyhelpMaps`. React and React DOM are shared singletons (`^19`).

Host `vite.config.ts`:

```ts
import { federation } from '@module-federation/vite';

federation({
  name: 'takemyhelp_host',
  remotes: {
    takemyhelp_maps: {
      type: 'module',
      name: 'takemyhelp_maps',
      entry: 'https://maps.example.com/remoteEntry.js', // http://localhost:5174/remoteEntry.js in dev
    },
  },
  shared: { react: { singleton: true }, 'react-dom': { singleton: true } },
});
```

Host usage (works with any router; the module never touches routing):

```tsx
const TakemyhelpMaps = lazy(() => import('takemyhelp_maps/TakemyhelpMaps'));

<Suspense fallback={null}>
  <div style={{ height: '100dvh' }}>
    <TakemyhelpMaps
      googleMapsApiKey={import.meta.env.VITE_GOOGLE_MAPS_BROWSER_KEY}
      mapId={import.meta.env.VITE_GOOGLE_MAPS_MAP_ID}
      apiBaseUrl={import.meta.env.VITE_API_BASE_URL}
      getAuthToken={() => auth.accessToken}
      initialLocation={customer.savedLocation}
      onLocationChange={(place) => saveDraftAddress(place)}
    />
  </div>
</Suspense>;
```

Add a type declaration in the host: `declare module 'takemyhelp_maps/TakemyhelpMaps';` (or import `TakemyhelpMapsProps` from this package). The container needs an explicit height.

See `src/types.ts` for every prop.

## Remaining API / backend requirements

1. **Confirm the nearby-experts contract**: query parameter names (the client sends `latitude`, `longitude`, `radiusKm`; configurable via `paramNames`), response envelope and field names. `services/experts.ts` is a best-effort adapter; pass `mapExpert` to override.
2. **CORS** on the backend for the host/maps origins, with the `Authorization` header allowed.
3. **Optional approved map locations**: if worker markers are wanted, the backend must return an explicitly approved, privacy-safe coordinate (for example a coarse or fuzzed point) and the host maps it via `resolveExpertLocation`.
4. Google Cloud: enable Maps JavaScript, Places (New) and Routes APIs; restrict the browser key by HTTP referrer; create a Map ID for the branded style.
