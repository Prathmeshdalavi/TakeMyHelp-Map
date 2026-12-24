# TakeMyHelp Maps

Premium, fast and accurate location experience for the TakeMyHelp home-services platform: address search, pin selection, nearby workers (3 km, expandable to 5 km), live tracking, routes and ETA.

> **Status:** version 1 of the host contract is implemented: the React remote (`apps/web`) and the Flutter package
> (`flutter/takemyhelp_maps`). Address search, routes, ETA and live tracking of workers are not built.

## Principles

- Separate repository now; integrated into the main Takemyhelp app later.
- **No duplicate backend.** The Spring Boot integration is a contract/module for the existing backend.
- PostgreSQL 18 + PostGIS 3.7 is the source of truth. Redis holds temporary live worker locations only.
- Google keys are never committed. Browser and server keys are separate and restricted.

## Layout

| Path                 | Purpose                                                                                                                                                |
| -------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `apps/`              | Deployable apps: `web`, `playground`                                                                                                                   |
| `packages/`          | Reusable libraries (map-core, map-components, map-config, map-types, map-utils, geo-utils, location-engine, routing-engine, places-engine, api-client) |
| `flutter/`           | The Flutter package the apps use, its example app, and a mirror of the host contract                                                                   |
| `infrastructure/`    | Docker, PostgreSQL, PostGIS, Redis, Nginx, monitoring, deployment templates                                                                            |
| `config/`            | Non-secret per-environment templates                                                                                                                   |
| `docs/`              | Architecture, Google Maps, API, PostGIS, Redis, WebSocket, Flutter, security, deployment                                                               |
| `scripts/`           | Setup, database, development, testing, deployment automation                                                                                           |
| `tests/`             | Unit, integration, e2e, performance, security                                                                                                          |
| `.github/workflows/` | CI                                                                                                                                                     |

## Getting started

```bash
corepack enable
pnpm install
pnpm typecheck
pnpm lint
```

Keys and settings: [docs/google-maps/configuration.md](docs/google-maps/configuration.md). See [CONTRIBUTING.md](CONTRIBUTING.md).
