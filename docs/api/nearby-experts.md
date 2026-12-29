# GET /api/v1/customers/me/nearby-experts

Consumed as-is; the contract is owned by the Takemyhelp backend and is **not** changed here.

- Auth: customer bearer token (supplied by the host).
- Default radius 3 km, maximum 5 km. Only eligible, active, online workers with fresh locations. PostGIS search with SQL great-circle fallback.
- **The response contains no worker coordinates.**

## What the client assumes (to confirm with the backend team)

| Item           | Assumption                                                          | Where to change                                |
| -------------- | ------------------------------------------------------------------- | ---------------------------------------------- |
| Query names    | `latitude`, `longitude`, `radiusKm`                                 | `paramNames` option of `createApiClient`       |
| Envelope       | bare array, or `data` / `content` / `experts` / `items` / `results` | `extractExpertList`                            |
| Display fields | `name`, distance, availability, rating, avatar, if present          | `services/experts.ts`, or the `mapExpert` prop |

Errors: 401/403 show a sign-in message, 5xx and network failures a retry state, an empty list offers the 5 km expansion.
