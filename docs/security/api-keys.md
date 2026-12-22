# API keys and secrets

Keys, restrictions, storage and rotation are described in
[Google Maps configuration](../google-maps/configuration.md).

Rules for this repository:

- No real key is committed. Local values live in gitignored files (`apps/web/.env.local`,
  `android/local.properties`, `ios/Flutter/Secrets.xcconfig`); `.env.example` values stay empty.
- `apps/web/src/config/rules.ts` defines a usable browser key and Map ID. The production build
  (`apps/web/tooling/env.ts`) refuses anything else and any other `VITE_` variable, and scans its output
  for known credential patterns. Passing proves the format only, not that a key is genuine or restricted.
- `apps/web/tooling/security.test.ts` scans the repository and checks the Docker and CI settings;
  `apps/web/scripts/check-image.sh` checks a built server image before release, and
  `check-context.sh` checks what enters the Docker build.
- The module never stores credentials and never receives the dashboard's or app's bearer token.
