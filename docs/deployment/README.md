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

A production build also refuses any `VITE_*` variable named like a secret (`SERVER`, `SECRET`, `TOKEN`,
`PASSWORD`, `PRIVATE`). The values are fixed at build time: a new key or Map ID needs a new build.

## Build and run

```bash
docker build -f apps/web/Dockerfile -t maps-remote:<version> \
  --build-arg VITE_GOOGLE_MAPS_BROWSER_KEY --build-arg VITE_GOOGLE_MAPS_MAP_ID .
docker run -d -p 8088:80 maps-remote:<version>
sh apps/web/scripts/smoke-server.sh http://localhost:8088
```

Without Docker: `pnpm --filter @takemyhelp/maps-web build`, then serve `apps/web/dist` with the rules in
`apps/web/deploy/nginx.conf`.

The build checks its own output (`apps/web/scripts/verify-dist.mjs`): only `remoteEntry.js` and `assets/`,
no `index.html`, no source maps, no preview data, no full-screen legacy code.

## Enabling it in the dashboard (host repository, needs its owner's approval)

Do these **in order**. The host's nginx resolves the upstream name when it starts, so mounting the proxy
file before the service exists can stop the dashboard from starting.

1. Deploy the `maps-remote` service on the dashboard's network and check `/healthz`.
2. Apply the approved policy changes in [docs/security/csp-for-host.md](../security/csp-for-host.md).
3. Mount `maps-remote.conf` (from the host's `maps-remote.conf.example`).
4. Build the dashboard with `VITE_MAPS_REMOTE_URL=/maps-remote/remoteEntry.js`.

Rollback: empty `VITE_MAPS_REMOTE_URL` and remove the proxy file; the dashboard shows its coordinate inputs.
