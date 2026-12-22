# Deployment

1. `pnpm install && pnpm --filter @takemyhelp/maps-web build` produces `apps/web/dist` (`remoteEntry.js` + assets).
2. Host the folder on any static host / CDN. Serve `remoteEntry.js` with CORS allowing the host app's origin and a short cache lifetime (assets are content-hashed and can be cached long).
3. Point the host's `remotes.takemyhelp_maps.entry` at the deployed URL.
4. Keep separate development and production keys and referrer lists.
5. CSP: allow `maps.googleapis.com`, `maps.gstatic.com`, `routes.googleapis.com` and the backend origin.
