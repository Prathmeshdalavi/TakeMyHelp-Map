# Deploying the maps remote

## Architecture

```
browser ── dashboard nginx ──┬── /            dashboard files
   (one origin, CSP here)    ├── /api/        Spring Boot
                             └── /maps-remote/  ──▶ maps-remote container (nginx)
                                                    remoteEntry.js, assets/   (nothing else)
```

## Environment (build time of the remote)

| Variable                       | Required | Notes                                                                              |
| ------------------------------ | -------- | ---------------------------------------------------------------------------------- |
| `VITE_GOOGLE_MAPS_BROWSER_KEY` | yes      | Web Admin key: Maps JavaScript API only, restricted by referrer. Public once built |
| `VITE_GOOGLE_MAPS_MAP_ID`      | yes      | Map ID of type JavaScript. `DEMO_MAP_ID` is refused                                |

Every build refuses empty, placeholder, demo, malformed or space-padded values and any other `VITE_*`
variable. It cannot tell whether a key is genuine or restricted, and a Docker build cannot tell whether the
browser key is really the server key. The values are fixed at build time: a new key or Map ID needs a new
build. See [Google Maps configuration](../google-maps/configuration.md).

## Build and run

```bash
docker build -f apps/web/Dockerfile -t maps-remote:<version> \
  --build-arg VITE_GOOGLE_MAPS_BROWSER_KEY --build-arg VITE_GOOGLE_MAPS_MAP_ID .
docker run -d -p 8088:80 maps-remote:<version>
sh apps/web/scripts/check-image.sh maps-remote:<version>   # required: refuses CI images and stray files
sh apps/web/scripts/smoke-server.sh http://localhost:8088
```

Without Docker: `pnpm --filter @takemyhelp/maps-web build`, then serve `apps/web/dist` with the rules in
`apps/web/deploy/nginx.conf`.

The build checks its own output (`apps/web/scripts/verify-dist.mjs`): only `remoteEntry.js` and `assets/`,
no `index.html`, no source maps, no preview data, no full-screen legacy code.

## Before releasing a mobile app

A refused Android key cannot be detected by the app, so check each signed release build on a phone. See
"A refused key cannot be detected" in [the package README](../../flutter/takemyhelp_maps/README.md).

## Camera behaviour of the web location picker

A typed, device or host-supplied point is brought to street level (zoom 15) while the map is still at the
zoom it opened with. A zoom the user chose is never changed, and picking on the map never zooms.

## Enabling it in the dashboard (host repository, needs its owner's approval)

Do these **in order**. The host's nginx resolves the upstream name when it starts, so mounting the proxy
file before the service exists can stop the dashboard from starting.

1. Deploy the `maps-remote` service on the dashboard's network and check `/healthz`.
2. Apply the approved policy changes in [docs/security/csp-for-host.md](../security/csp-for-host.md).
3. Mount `maps-remote.conf` (from the host's `maps-remote.conf.example`).
4. Build the dashboard with `VITE_MAPS_REMOTE_URL=/maps-remote/remoteEntry.js`.

Rollback: empty `VITE_MAPS_REMOTE_URL` and remove the proxy file; the dashboard shows its coordinate inputs.
