# Module Federation integration

## Remote

| Item           | Value                                                              |
| -------------- | ------------------------------------------------------------------ |
| Remote name    | `takemyhelp_maps`                                                  |
| Entry file     | `remoteEntry.js` (from `pnpm --filter @takemyhelp/maps-web build`) |
| Exposed module | `./TakemyhelpMaps` (default export, a React component)             |
| Shared         | `react`, `react-dom` as singletons, `^19`                          |
| Dev URL        | `http://localhost:5174/remoteEntry.js`                             |

## Host `vite.config.ts`

```ts
import { federation } from '@module-federation/vite';

federation({
  name: 'takemyhelp_host',
  remotes: {
    takemyhelp_maps: {
      type: 'module',
      name: 'takemyhelp_maps',
      entry: 'https://maps.example.com/remoteEntry.js',
    },
  },
  shared: { react: { singleton: true }, 'react-dom': { singleton: true } },
});
```

## Host usage

```tsx
const TakemyhelpMaps = lazy(() => import('takemyhelp_maps/TakemyhelpMaps'));

<Suspense fallback={null}>
  <div style={{ height: '100dvh' }}>
    <TakemyhelpMaps
      googleMapsApiKey={key}
      mapId={mapId}
      apiBaseUrl={api}
      getAuthToken={() => auth.token}
      initialLocation={saved}
      onLocationChange={save}
      onRouteSelect={onRoute}
      onMapEvent={onEvent}
      serviceZones={zones}
    />
  </div>
</Suspense>;
```

Add `declare module 'takemyhelp_maps/TakemyhelpMaps';` to the host, or import `TakemyhelpMapsProps`.

## Props and events

See `apps/web/src/types.ts`. Highlights: `initialLocation`, `defaultRadiusKm` / `maxRadiusKm` (capped at 5), `serviceZones`, `resolveExpertLocation` (privacy gate), `mapExpert`; events `onLocationChange`, `onRouteSelect`, `onMapEvent` (click, idle, maptype), `onExpertSelect`.

## Extensibility (mapping only)

| Need                                      | Prop / event                                                                                                   |
| ----------------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| Start at a known place                    | `initialLocation`, `initialAddressLabel`                                                                       |
| Radius rules                              | `defaultRadiusKm`, `maxRadiusKm` (capped at 5)                                                                 |
| Service areas                             | `serviceZones` (circle or polygon), `selectedZoneId`, `onZoneSelect`                                           |
| Custom markers                            | `resolveExpertLocation` returns approved coordinates, which render as clustered helper markers                 |
| Show a helper travelling to a destination | `tracking: { expertLocation, destination, markerLabel?, travelMode? }`; route and ETA come from the Routes API |
| React to the user                         | `onLocationChange`, `onRouteSelect`, `onMapEvent`, `onExpertSelect`                                            |

Everything else (cards, actions, messaging, booking) is rendered by the host around the module.

## Isolation guarantees

- All CSS is prefixed `tmh-` and scoped under `.tmh-root`; the reset uses `:where()` so it adds no specificity.
- The module owns its `QueryClient` and never touches the host router.
- React is a shared singleton, so there is one React instance.
