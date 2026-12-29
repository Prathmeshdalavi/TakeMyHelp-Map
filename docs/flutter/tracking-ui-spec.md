# Customer tracking: UI/UX specification (Phase 1)

Status: **approved** (2026-12-26). The screen and state rules are implemented and widget-tested, not yet seen on a
device.

**Looks are set by the mock-ups,** [../design/tracking-mockups.html](../design/tracking-mockups.html), which
win over this text. Differences are listed in
[tracking-mockup-conformance.md](../design/tracking-mockup-conformance.md).

## 1. Principles

- The map is the screen; everything else floats over it.
- One glance answers "where is my helper and when will they arrive".
- Never show a number the data does not support. Old data looks old; missing data is hidden.
- The camera belongs to the customer as soon as they touch it.
- Original TakeMyHelp design. Snabbit informs the feel only.

## 2. Tokens

| Token         | Value                             | Use                                            |
| ------------- | --------------------------------- | ---------------------------------------------- |
| `orange`      | `#FF6200`                         | Primary button, route, helper marker, progress |
| `orangeLight` | `#FF8133` (orange with 20% white) | Gradient end                                   |
| `orangeTint`  | `#FFF2EB` (orange 8% on white)    | Banners, chips                                 |
| `ink`         | `#111111`                         | Text, home marker                              |
| `inkMuted`    | ink at 64% on white               | Secondary text                                 |
| `hairline`    | ink at 10%                        | Dividers                                       |
| `white`       | `#FFFFFF`                         | Cards, sheet                                   |

Gradient: `orange` to `orangeLight`, left to right, on the primary button and arrival banner only.

Contrast rules:

- Text on orange is `ink` (about 6.3:1). White on orange (about 3.0:1) is not used for text.
- Orange is not used for body text on white (about 3.0:1); icons and shapes only.
- No red or green. Problems use ink, an icon and plain words, so meaning never depends on colour.

Type: inherits the host theme's font (the customer app's Figtree). ETA 30/700, arrived title 20/700, headline
and names 14/700, caption 13/400. Spacing as in the mock-ups. Radius: card 20, sheet top 28, buttons 12. One
soft shadow (`ink` 12%, blur 24, y 8). Touch targets at least 48 dp, even where the drawn button is smaller.

## 3. Main screen

```
+------------------------------+
| (<)                     (?)  |  back, help
| +--------------------------+ |
| | Ravi is on the way       | |  status card
| | 8 min      1.4 km        | |
| | Updated just now         | |
| +--------------------------+ |
|                              |
|        [helper]              |
|            \___              |
|                \             |
|               [home]    (+)  |  controls
|                         (-)  |
|  [ Show route ]         (o)  |  follow pill, my location
| +--------------------------+ |
| | ----                     | |  helper sheet, collapsed
| | (R) Ravi  4.8   [ Call ] | |
| +--------------------------+ |
+------------------------------+
```

| Element       | Behaviour                                                                                                                 |
| ------------- | ------------------------------------------------------------------------------------------------------------------------- |
| Home marker   | Ink teardrop pin with a white house glyph; anchored at its tip; never moves                                               |
| Helper marker | 44 dp orange disc, white ring, ink direction arrow that turns with travel. Shape and colour both differ from home         |
| Route         | 5 dp orange over a 9 dp white casing; only the part still to travel. Grey (ink 40%) when stale                            |
| Status card   | Headline, ETA, remaining distance, last update. Announced to screen readers when the stage changes, not on every position |
| Zoom          | `+` and `-`                                                                                                               |
| My location   | Centres on the customer's phone and stops following                                                                       |
| Show route    | Appears only after the customer moves the map; fits helper and home and follows again                                     |
| Back, help    | Call host callbacks                                                                                                       |

### Helper sheet

Snap points: **collapsed** (90 dp plus the safe area), **half** (37.2%), **expanded** (70%). Drag
anywhere on the header, or tap the handle; content scrolls when expanded.

- Collapsed: initial or photo, first name, rating, Call.
- Half: adds service name, a stage line (Assigned, On the way, Arrived) and the address label.
- Expanded: adds "Get help", which appears once the sheet passes half, and any host-supplied rows. No prices,
  payment or cancellation here.

Call is shown only when the host supplies `onCallHelper`; the package never holds a phone number.

## 4. Movement

- Marker: glides from the previous to the new position along the route, over the time between updates
  (0.5 to 5 s). A jump over 500 m, or a return from stale, moves at once.
- Heading: turns the short way round; unchanged below 5 m of movement.
- Sheet, cards, banner and pill: 250 ms fade and ease. Buttons shrink to 95% while pressed. Loading bars
  shimmer. The helper marker fades in and out.
- Reduced motion (`MediaQuery.disableAnimations`): no glide, pulse or sheet easing.

## 5. Camera

| Mode      | Entered by                                        | Camera                                                                                              |
| --------- | ------------------------------------------------- | --------------------------------------------------------------------------------------------------- |
| Following | First load; "Show route"                          | Refits when a point leaves what was framed, or all fit in less than half of it; at most once in 5 s |
| Free      | Any touch on the map, zoom buttons, "My location" | **Never moved by the app**: not by updates, stage changes, sheet drags or returning to the screen   |

Markers and route keep updating in both modes.

The map's padding follows the sheet once it comes to rest. While following, the route is framed again; where too
little map is left for that, the helper is kept in the middle. A map the customer has moved slides to the helper
only if the sheet hid a helper they could see, at the same zoom.

## 6. States

Thresholds are proposals and configurable.

| State                | Trigger                                             | Screen                                                                                   |
| -------------------- | --------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| Loading              | No snapshot or map yet                              | Map placeholder, shimmering card and sheet. After 15 s: retry                            |
| Map failed           | Map never reports ready                             | "The map could not load", retry; status card and sheet stay usable                       |
| Waiting for location | Assigned, no position yet                           | Home only; "Ravi is assigned"; no ETA                                                    |
| Live                 | Position younger than 60 s                          | Section 3                                                                                |
| Stale location       | Position 60 s to 5 min old                          | Grey marker and route, "Last seen 2 min ago", ETA shown as "about 8 min"                 |
| Helper offline       | Position over 5 min old, or source says not sharing | Faded marker at the last point; no ETA or distance; "We can't see Ravi's location"; Call |
| Network disconnected | Source reports no connection                        | Banner "You're offline. Showing the last update."; ages keep counting; retries itself    |
| Reconnecting         | Source retrying                                     | Small spinner in the banner                                                              |
| Route unavailable    | Position but no route                               | Markers only; ETA and distance hidden; "Arrival time unavailable"                        |
| Permission denied    | "My location" refused                               | Tracking unaffected. Small sheet: why it is used, "Not now"                              |
| Permission blocked   | Denied for good                                     | Same, with "Open settings"                                                               |
| Phone location off   | Location service disabled                           | Same, with "Turn on location"                                                            |
| Arrived              | Stage arrived                                       | Gradient banner "Ravi has arrived"; no ETA or route; "View booking"                      |
| Ended                | Completed or cancelled                              | Full card with the outcome and "Back"; updates stop                                      |
| Error                | Source fails for another reason                     | "Couldn't load tracking", retry                                                          |

When several apply, the first wins: ended, arrived, network, offline, stale, live. Location permission states
overlay any of them, because they concern only the customer's own dot.

"Network disconnected" means the customer's phone; "offline" means the helper is not reporting.

## 7. Phone sizes

Portrait, from 360 x 640 dp to 430 x 932 dp; checked at 360 x 640, 360 x 800, 390 x 844, 412 x 915, 430 x 932.

- Safe areas and the Android gesture bar are respected.
- Short phones keep the same card; it scrolls if it does not fit above the sheet.
- Text scale up to 2.0: cards grow and the sheet scrolls; the distance wraps under the ETA; no clipping.
- Landscape is not in the mock-ups. Back, the status card and the helper sheet share a panel at the left, 280 to
  340 wide (up to 400 with large text). Help is at the top right, the map buttons at the bottom right and
  "Show route" beside the panel. The map is padded by the panel, so the sheet never covers it, and the offline
  banner is over the map. All stay clear of the system bars.
