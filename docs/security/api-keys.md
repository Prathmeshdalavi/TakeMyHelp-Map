# API keys and secrets

| Key             | Used by      | Restrictions                                                       | APIs                                             |
| --------------- | ------------ | ------------------------------------------------------------------ | ------------------------------------------------ |
| Web browser key | `apps/web`   | HTTP referrers: your domains and `http://localhost:5174/*` for dev | Maps JavaScript, Places (New), Geocoding, Routes |
| Android key     | Flutter apps | Package name + SHA-1 signing certificate                           | Maps SDK for Android                             |
| iOS key         | Flutter apps | Bundle identifier                                                  | Maps SDK for iOS                                 |

Rules:

- Keys live in untracked `.env.local` files (`.env*` is gitignored; only `.env.example` is tracked, with placeholders).
- `validateEnv` (`apps/web/src/config/env.ts`) rejects missing or placeholder keys and refuses a `VITE_DEV_AUTH_TOKEN` in a production build.
- The module never stores credentials. The host supplies the bearer token through `getAuthToken`.
- The browser key is public by nature; its security comes from referrer and API restrictions, so keep them tight.
- No database credentials or backend secrets exist in this repository.
- Set a billing budget and quota alerts on the Google Cloud project.
