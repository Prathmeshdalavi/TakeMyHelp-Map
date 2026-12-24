# Content-Security-Policy changes for host approval

**Status:** the policy belongs to the dashboard (`admin-web/security-headers.ts`, `nginx.conf.template` and the
`CSP_*` settings in its `docs/maps-integration-setup.md`). Loading the script under it has been tried with the real
remote: it needed `data:` in `connect-src`, now added. No key allowed the test address, so drawn tiles, labels and
Advanced Markers have **not** been checked under it.

Source: [Google's Maps JavaScript CSP guide](https://developers.google.com/maps/documentation/javascript/content-security-policy).
Re-read it before applying.

| Directive     | Host's `GOOGLE_MAPS_CSP` today               | Google's guide additionally lists                                                     |
| ------------- | -------------------------------------------- | ------------------------------------------------------------------------------------- |
| `script-src`  | `maps.googleapis.com`                        | `'unsafe-eval'`, `blob:`, wider `*.googleapis.com`, `*.gstatic.com`, `*.google.com`   |
| `connect-src` | `maps.googleapis.com`, gstatic, `data:`      | `https://*.googleapis.com`, `*.google.com`, `https://*.gstatic.com`, `data:`, `blob:` |
| `img-src`     | gstatic, googleapis, ggpht                   | `*.google.com`, `*.googleusercontent.com`                                             |
| `frame-src`   | not set (falls back to `default-src 'self'`) | `*.google.com`                                                                        |
| `worker-src`  | `blob:`                                      | `blob:`                                                                               |

## Referrer policy (needed for a restricted key)

The dashboard sends `Referrer-Policy: no-referrer` by default, under which a referrer-restricted browser key is
refused. A deployment with maps sets `CSP_REFERRER_POLICY=strict-origin-when-cross-origin`, which sends only the
origin to other sites.

## Recommendation

1. Do not widen anything in advance. Turn the remote on in a **staging** dashboard with a restricted key,
   open `LocationPicker` and `ZoneMap`, and add only what the console reports as blocked and is needed.
2. Do not add `'unsafe-inline'` to `script-src`.
3. `'unsafe-eval'` weakens the whole dashboard, not just the map. Add it only if the map fails without it
   and the owner accepts that. Google's guide recommends a nonce-based strict policy instead, which would
   need host and remote work.
4. `frame-src` has no slot in the nginx template today.
