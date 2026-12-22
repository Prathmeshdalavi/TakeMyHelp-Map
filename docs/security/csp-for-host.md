# Content-Security-Policy changes for host approval

**Status: proposal. Nothing here is applied, and this repository cannot apply it.** The policy belongs to
the dashboard (`admin-web/security-headers.ts` and `nginx.conf.template`). Not yet tested with a real key.

Source: [Google's Maps JavaScript CSP guide](https://developers.google.com/maps/documentation/javascript/content-security-policy).
Re-read it before applying.

| Directive     | Host's `GOOGLE_MAPS_CSP` today               | Google's guide additionally lists                                                     |
| ------------- | -------------------------------------------- | ------------------------------------------------------------------------------------- |
| `script-src`  | `maps.googleapis.com`                        | `'unsafe-eval'`, `blob:`, wider `*.googleapis.com`, `*.gstatic.com`, `*.google.com`   |
| `connect-src` | `maps.googleapis.com`                        | `https://*.googleapis.com`, `*.google.com`, `https://*.gstatic.com`, `data:`, `blob:` |
| `img-src`     | gstatic, googleapis, ggpht                   | `*.google.com`, `*.googleusercontent.com`                                             |
| `frame-src`   | not set (falls back to `default-src 'self'`) | `*.google.com`                                                                        |
| `worker-src`  | `blob:`                                      | `blob:`                                                                               |

## Referrer policy (needed for a restricted key)

The dashboard sends `Referrer-Policy: no-referrer`. A browser key restricted by HTTP referrer, as it must be,
is then expected to be refused. `strict-origin-when-cross-origin` sends only the origin to other sites and
would be enough. Not yet tested with a real key.

## Recommendation

1. Do not widen anything in advance. Turn the remote on in a **staging** dashboard with a restricted key,
   open `LocationPicker` and `ZoneMap`, and add only what the console reports as blocked and is needed.
2. Do not add `'unsafe-inline'` to `script-src`.
3. `'unsafe-eval'` weakens the whole dashboard, not just the map. Add it only if the map fails without it
   and the owner accepts that. Google's guide recommends a nonce-based strict policy instead, which would
   need host and remote work.
4. `frame-src` has no slot in the nginx template today.
