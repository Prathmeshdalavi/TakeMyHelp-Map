# Map development roadmap

Based on [MAP_PROJECT_AUDIT.md](MAP_PROJECT_AUDIT.md). One phase at a time, each ending with a report of work
done, files changed, commands and results, remaining issues and the next phase. No push, deploy or main app
change without approval.

## Decisions

Made by the owner after Phase 0 (2026-12-26):

- The customer tracking screen is built in **Flutter from the start**, as an independent package in this
  repository. The earlier proposal for a React `apps/tracking` is withdrawn.
- The React project and its published dashboard components stay unchanged and serve as a reference.
- Tracking data is mocked. No backend, live GPS, WebSocket, booking, payment, sign-in or worker app work.
- The main customer app is not modified.
- Colours: `#FF6200`, `#111111`, `#FFFFFF`.
- [design/tracking-mockups.html](design/tracking-mockups.html) is the authoritative visual reference; see
  [design/tracking-mockup-conformance.md](design/tracking-mockup-conformance.md).

## Phase 1 documents

| Document                                                                           | Contents                                                                |
| ---------------------------------------------------------------------------------- | ----------------------------------------------------------------------- |
| [flutter/tracking-ui-spec.md](flutter/tracking-ui-spec.md)                         | Design tokens, screen, sheet, movement, camera, states, phone sizes     |
| [design/tracking-mockups.html](design/tracking-mockups.html)                       | Drawn mock-ups of the main states                                       |
| [flutter/tracking-architecture.md](flutter/tracking-architecture.md)               | Package choice, layout, data boundary, components, Google configuration |
| [flutter/tracking-integration-handoff.md](flutter/tracking-integration-handoff.md) | Replaced by the integration guide                                       |
| [flutter/tracking-integration-guide.md](flutter/tracking-integration-guide.md)     | Phase 7: public API and integration guide                               |

## Not approved

Customer-visible live worker coordinates are **not approved**. The tracking screen has run with mock data only. Blockers and
open decisions: [integration guide](flutter/tracking-integration-guide.md), sections 1, 2 and 11.

## Phases

| Phase                      | Work                                                                                              | Done when                                                                                              |
| -------------------------- | ------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| 0. Audit                   | Repository audit                                                                                  | **Complete** (2026-12-26)                                                                              |
| 1. Design and architecture | The four documents above                                                                          | **Approved** (2026-12-26)                                                                              |
| 2. Foundation              | Package scaffold, models, `TrackingSource`, state and freshness rules, theme, mock source, CI job | **Complete** (2026-12-26), run locally; CI not yet run                                                 |
| 3. Screen                  | Map surface, markers, route, status card, sheet, controls, every state                            | **Code and widget tests complete** (2026-12-26). Open: Android build and a real map, waiting for a key |
| 4. Movement and camera     | Scripted mock journey, marker motion, following and free camera, fault scenarios                  | **Code and tests complete** (2026-12-26). Open: check by hand on a device                              |
| 5. Polish                  | Transitions, reduced motion, text scale, the five phone sizes, performance                        | **Code and tests complete** (2026-12-26). Frame timing recorded in Phase 6                             |
| 6. Verification            | Full test run, device checklist, existing React checks re-run                                     | Android verified on one phone (2026-12-26), see flutter/tracking-phase6-test-report.md. iOS not run    |
| 7. Handoff                 | Final public API and integration guide                                                            | Written and corrected (2026-12-26), awaiting approval. Live location sharing **not approved**          |

## Needed from the owner

Flutter may write to its SDK folder on C: (approved 2026-12-26). Caches are in `D:\tmh-tracking-cache`.

| Need                                                                          | Before  |
| ----------------------------------------------------------------------------- | ------- |
| An Android key for Maps SDK for Android, in the gitignored `local.properties` | Phase 3 |
| An Android phone or emulator                                                  | Phase 3 |
| A Mac and iOS key, only if iOS must be verified                               | Phase 6 |

## Outside this roadmap

These belong to the main application and need separate approval: an endpoint giving a customer the assigned
helper's position, the worker app sending its location, an "on the way" signal, server-side routes and ETA, a
contract version change, and wiring the screen into the customer app.
