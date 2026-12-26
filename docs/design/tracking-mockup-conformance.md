# Tracking screen against the approved mock-ups

[tracking-mockups.html](tracking-mockups.html) is the **authoritative visual reference** (owner, 2026-12-26). A
different design, layout or palette needs the owner's approval. Where the
[specification](../flutter/tracking-ui-spec.md) disagrees about looks, the mock-ups win.

One CSS pixel of the mock-up is one logical pixel (dp) in Flutter.

## Differences found and corrected (Phase 4)

| Element         | Mock-up                               | Flutter before                    |
| --------------- | ------------------------------------- | --------------------------------- |
| Round buttons   | 40 circle                             | 48 circle                         |
| Back, help      | `‹` chevron, plain `?`                | Arrow, circled question mark      |
| My location     | Bullseye `◎`                          | Crosshair                         |
| Show route      | White pill, text only                 | Outlined button with a route icon |
| Status card     | Headline 14 bold, arrival 30 bold     | 15, and 32 or 24                  |
| Network lost    | Age only                              | Distance and age                  |
| Arrived         | Title 20, "View booking ›"            | Title 22, bold text button        |
| Collapsed sheet | 88 high                               | About 108                         |
| Helper name     | 14 bold                               | 18                                |
| Call            | Text only                             | Phone icon and text               |
| Stage line      | "Assigned → On the way → Arrived"     | Dots before each stage            |
| Address         | "Home · " and the label               | Label only                        |
| Permission      | Handle, "Not now" left, button right  | No handle, both at the left       |
| Helper marker   | 44 disc, short arrow                  | 46 disc, longer arrow             |
| Home marker     | 30 × 41 pin                           | 34 × 46 pin                       |
| Half sheet      | About 228 high (37.5%), no "Get help" | 45%, with "Get help"              |
| Loading bars    | Aligned left                          | (new in this check) centred       |

## Kept differences, for the owner to accept or reject

| Element                   | Difference                                    | Reason                                        |
| ------------------------- | --------------------------------------------- | --------------------------------------------- |
| Touch targets             | Buttons look 40 or 44 but respond over 48     | Accessibility; the look is unchanged          |
| Back while loading        | Shown; the mock-up has no buttons             | Otherwise a slow load cannot be left          |
| Reconnecting              | Small spinner in the offline banner           | Specification; the mock-up draws offline only |
| Expanded sheet            | "Get help" appears once the sheet passes half | Specification; the mock-up stops at half      |
| Large text, short screens | Cards grow and scroll                         | The mock-up shows one size                    |
| Arrived banner            | The whole banner opens the booking            | A 48 target without making the banner taller  |
| Font                      | The app's font, not `system-ui`               | The screen follows the host theme             |
| Zoom in                   | Drawn 2 higher than the mock-up               | Keeps the three 48 targets from overlapping   |

## Not drawn in the mock-ups

Waiting for a position, tracking failed, map failed, visit completed, booking cancelled, and offline before
any data. They reuse the same card, type sizes and colours.

## Phase 5 corrections

| Element                 | Was                              | Now, as the mock-up                   |
| ----------------------- | -------------------------------- | ------------------------------------- |
| Collapsed sheet         | 90                               | 88                                    |
| Half sheet              | "Get help" showed on tall phones | Hidden until the sheet passes half    |
| Offline banner          | 4 from the top                   | 12 from the top, over the card's edge |
| Card heights            | About 5 short                    | 104, 90 and 72                        |
| Zoom and locate spacing | Even                             | Location set apart                    |
| Loading bars            | Card 82 high, sheet bars off     | Card 90, bars at the drawn places     |

With large text the offline banner takes its own space, so that it does not hide the card.

## How it was checked

The rectangles of the cards, sheet, buttons, pill, banner and loading bars were read from the mock-up in a
browser, and the same elements measured in the Flutter screen at 288 × 608 with the mock-up's data, in all
eight states. They agree within 3 except where text decides the size: Roboto is wider than the mock-up's
`system-ui`, so "You can call Ravi." wraps and that card is 80 high, not 62. The renders were also compared by
eye over a drawn copy of the mock-up's map.

The test renderer has no glyph for `★` and `→`; both display on the tested phone.

## Real map (Phase 6)

Checked on a physical Android phone. Details are in the [test report](../flutter/tracking-phase6-test-report.md).

| Element          | Mock-up          | On the real map                                                           |
| ---------------- | ---------------- | ------------------------------------------------------------------------- |
| Ground and roads | `#ececec`, white | Matches at most zoom levels                                               |
| Land up close    | Flat             | **Differs:** shaded darker around zoom 16 to 17                           |
| Buildings        | None             | 3D layer off                                                              |
| Labels           | None             | Street and area names kept, muted, so the customer can tell where this is |
| Route, markers   | As drawn         | Match                                                                     |
| Google logo      | Not drawn        | Shown above the sheet, as Google requires                                 |
| Sheet raised     | Helper in view   | Matches in portrait                                                       |
| Landscape        | Not drawn        | Card and sheet in a panel at the left, same cards, type and colours       |

The labels are a kept difference for the owner to accept or reject.
