# Google Maps configuration

How to set up Google Cloud and give each part of the module its settings. Nothing here has been applied:
the Cloud project, keys and Map ID do not exist in this repository, and no real key has been tested.

Google changes prices and console screens. Check the linked pages before relying on a number.

## Which APIs, and when

| API                  | Used by                          | Now                      |
| -------------------- | -------------------------------- | ------------------------ |
| Maps JavaScript API  | web remote (admin dashboard)     | needed                   |
| Maps SDK for Android | Flutter customer and worker apps | needed                   |
| Maps SDK for iOS     | Flutter customer and worker apps | needed                   |
| Places API (New)     | address search                   | later, do not enable yet |
| Geocoding API        | address from a pin               | later, do not enable yet |
| Routes API           | route and ETA                    | later, do not enable yet |

## 1. Project and billing

1. Create a Google Cloud project. Use a separate one for development and production if you can: quotas,
   budgets and usage are then separate.
2. Link a billing account; normal use needs one. Google also offers a limited demo key for prototyping
   without billing, which is not for production.
3. Enable only the three APIs marked "needed".

[Prices](https://developers.google.com/maps/billing-and-pricing/pricing) are per SKU with a monthly free
allowance. Checked December 2026: Maps SDK loads without a Map ID are free; web map loads get 10,000 free a
month, then USD 7 per 1,000. [India pricing](https://developers.google.com/maps/billing-and-pricing/pricing-india),
if your billing and usage qualify, has higher allowances and lower rates.

**Budgets do not cap spending.** A budget only sends alerts. To cap usage, lower the API's daily quota
(Google Maps Platform, Quotas); requests fail once it is reached. To stay within a monthly allowance, divide
it by 31 (10,000 gives 322 a day). See [managing costs](https://developers.google.com/maps/billing-and-pricing/manage-costs).

## 2. Keys and restrictions

Create one key per app and platform. Every key gets one application restriction **and** an API restriction.

| Key               | Application restriction           | API restriction            |
| ----------------- | --------------------------------- | -------------------------- |
| Android, customer | `com.takemyhelp.customer` + SHA-1 | Maps SDK for Android       |
| Android, worker   | `com.takemyhelp.worker` + SHA-1   | Maps SDK for Android       |
| iOS, customer     | `com.takemyhelp.customer`         | Maps SDK for iOS           |
| iOS, worker       | `com.takemyhelp.worker`           | Maps SDK for iOS           |
| Web admin         | HTTP referrers                    | Maps JavaScript API        |
| Server (later)    | backend's outgoing IP addresses   | only the services it calls |

Keys inside a web bundle or an app can be read by anyone; the restrictions are what protect them. The server
key has no such exposure and must never get one. See [key security](https://developers.google.com/maps/api-security-best-practices).

The Flutter example app uses `com.takemyhelp.maps_example`; give it a development key only.

### Android SHA-1 fingerprints

Register **every** certificate an app is signed with, each with its package name:

- debug, one per developer machine: run `./gradlew signingReport` in the app's `android/` folder;
- release or upload key: the same command once release signing is configured;
- Play App Signing: Play Console, App integrity, app signing certificate.

The customer and worker release builds are currently signed with the **debug** key. Set up real release
signing before creating production keys.

### iOS bundle IDs

Restrict each iOS key to its app's bundle ID, exactly as in Xcode.

### Web HTTP referrers

The referrer is the page that shows the map, which is the **dashboard**, not the server that hosts the
remote. Use for example `https://admin.example.com/*`. Put `http://localhost:5174/*` (and the dashboard's
local address) on a separate development key, never on the production key.

**Known blocker:** the dashboard currently sends `Referrer-Policy: no-referrer`, so Google receives no
referrer and a referrer-restricted key is expected to be refused. The dashboard's owner has to relax it, for
example to `strict-origin-when-cross-origin`. See [host policy changes](../security/csp-for-host.md). Not yet
tested with a real key.

## 3. Map ID

Needed by the web map (Advanced Markers). In Google Maps Platform, Map management, create a Map ID of type
**JavaScript**; attach a style if you want one. It is not a secret.

`DEMO_MAP_ID` is for testing only. The mobile apps use no Map ID, which also keeps their map loads free.

## 4. Local development

**Web.** `cp apps/web/.env.example apps/web/.env.local`, fill in a development key and Map ID, then
`pnpm --filter @takemyhelp/maps-web dev`. Without a Map ID, development shows a warning and
the map has no custom style or markers. To try it in demo mode, set `VITE_GOOGLE_MAPS_MAP_ID=DEMO_MAP_ID`;
builds refuse that value.

**Android.** Put `MAPS_ANDROID_KEY=<key>` in the app's `android/local.properties` (gitignored), or set it
as an environment variable. The manifest reads it through a placeholder; see
`flutter/takemyhelp_maps/example/android/app/build.gradle.kts`.

**iOS.** Put `MAPS_IOS_KEY=<key>` in `ios/Flutter/Secrets.xcconfig`, which must be gitignored. `AppDelegate`
passes it to `GMSServices.provideAPIKey`; see `flutter/takemyhelp_maps/example/ios`. Needs iOS 15.0 and a Mac
to build.

The customer and worker apps have no key setup yet; the Flutter package README lists the changes. The worker
app also declares no location permissions.

## 5. Production

| Setting                        | Given at               | Secret                  |
| ------------------------------ | ---------------------- | ----------------------- |
| `VITE_GOOGLE_MAPS_BROWSER_KEY` | web image build        | no, public once built   |
| `VITE_GOOGLE_MAPS_MAP_ID`      | web image build        | no                      |
| `MAPS_ANDROID_KEY`             | Android release build  | restrict; do not commit |
| `MAPS_IOS_KEY`                 | iOS release build      | restrict; do not commit |
| `GOOGLE_MAPS_SERVER_KEY`       | backend runtime, later | **yes**                 |

### What the web build checks

Every `vite build`, in every mode, refuses:

- an empty, placeholder, demo or malformed browser key or Map ID, or one with surrounding whitespace;
- any `VITE_` variable other than the two above, whatever it holds.

`pnpm build` then scans the output for credentials of the kinds it recognises (Google, AWS and GitHub keys,
private keys). Other kinds are not detected.

### What it cannot check

- **Whether a key is genuine or restricted.** Matching the format proves nothing about that. Only loading the
  map shows that Google accepts the key, and only the Cloud console shows its restrictions.
- **Whether the browser key is really the server key.** All Google keys look alike. The comparison works only
  when `GOOGLE_MAPS_SERVER_KEY` is set where the build runs; **Docker builds do not receive it**, so a server
  key pasted as the browser key passes and is published. Check which key you pass.
- **The key format itself.** `AIza` followed by 35 characters is what Google's examples look like; Google does
  not document it. If a genuine key is refused, correct `apps/web/src/config/rules.ts`.

### CI builds and releasing an image

`MAPS_CI_BUILD=true` lets CI compile without credentials: both settings must then be exactly
`ci-build-only`. Nothing technically limits the flag to CI, so the resulting image is labelled
`com.takemyhelp.maps.ci-build`. **Before deploying any image, run**

```bash
sh apps/web/scripts/check-image.sh maps-remote:<version>
```

It refuses CI images. It is a step you must run: nothing here stops an unchecked image from being deployed.

## 6. Storing and rotating secrets

- Never commit a key, paste one into an issue or chat, or put one in a `VITE_` variable unless it is the
  browser key.
- Keep production values in your deployment or CI secret store; keep local ones in gitignored files.
- The server key lives only in the backend's environment or secret manager.

To rotate a key: create the new one with the same restrictions, release it, watch usage per key until the old
one stops being used, then delete it. A web key changes with a new image build. A mobile key changes only when
users update the app, so keep the old key until they have. If a key leaks, restrict or delete it at once and
review usage.

## 7. Later: Places, Geocoding and Routes

Contract v1 has no operation for these, so they need new endpoints in the main application's backend and a
contract change, both owned by that repository. When that is approved:

- call them from the backend only, with the server key, restricted by IP address;
- enable Places API (New), Geocoding API and Routes API (the older Directions and Distance Matrix APIs are
  legacy);
- request only the fields you use, use session tokens for autocomplete, cache where Google's terms allow, and
  set a daily quota on each.

The browser code for these in `packages/places-engine`, `packages/location-engine` and
`packages/routing-engine` is not part of the published remote and must not be shipped with the browser key.
