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

| Element                   | Difference                                | Reason                                        |
| ------------------------- | ----------------------------------------- | --------------------------------------------- |
| Touch targets             | Buttons look 40 or 44 but respond over 48 | Accessibility; the look is unchanged          |
| Back while loading        | Shown; the mock-up has no buttons         | Otherwise a slow load cannot be left          |
| Reconnecting              | Small spinner in the offline banner       | Specification; the mock-up draws offline only |
| Expanded sheet            | "Get help" below the half-height content  | Specification; the mock-up stops at half      |
| Large text, short screens | Cards grow and scroll                     | The mock-up shows one size                    |
| Arrived banner            | The whole banner opens the booking        | A 48 target without making the banner taller  |
| Font                      | The app's font, not `system-ui`           | The screen follows the host theme             |

## Not drawn in the mock-ups

Waiting for a position, tracking failed, map failed, visit completed, booking cancelled, and offline before
any data. They reuse the same card, type sizes and colours.

## How it was checked

The Flutter screen was rendered at 288 × 608 with the mock-up's data, over a drawn copy of its map, and
compared state by state. The test renderer has no glyph for `★` and `→`; phones supply them from a fallback
font, which still needs checking on a device.

## Not yet matched

| Item                        | Phase                       |
| --------------------------- | --------------------------- |
| Map roads and colours       | Needs a real map and device |
| Shimmer on the loading bars | 5                           |
| Transitions between cards   | 5                           |
