# @takemyhelp/maps-web

The `maps` Module Federation remote for the TakeMyHelp admin dashboard. React 18.3.1, TypeScript, Vite.
Integration details: [docs/module-federation/integration.md](../../docs/module-federation/integration.md).

## Run locally

```bash
cp apps/web/.env.example apps/web/.env.local   # your own Web Admin key
pnpm install
pnpm --filter @takemyhelp/maps-web dev         # http://localhost:5174 (preview with sample data)
pnpm --filter @takemyhelp/maps-web test
pnpm --filter @takemyhelp/maps-web build       # needs a real key and Map ID; see docs/google-maps/configuration.md
```

## Layout

```
src/
  host/        exposed to the dashboard: manifest, LocationPicker, ZoneMap, contract copy, MapShell
  dev/         local stand-in for the dashboard (sample data, dev server only)
  features/    reusable map features; also the earlier full-screen experience
  federation/  TakemyhelpMaps (earlier full-screen entry, not exposed or bundled)
```

The earlier full-screen experience calls Places, Geocoding, Routes and the backend from the browser.
The host contract does not allow that, so it is kept in source only, covered by tests, until those
calls move to the backend.
