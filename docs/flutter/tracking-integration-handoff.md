# Customer tracking: integration handoff plan

**Replaced by the [API and integration guide](tracking-integration-guide.md).** The earlier plan in this file is
out of date; it remains in Git history at commit `9053fa6`.

> **Customer-visible live worker coordinates are NOT approved**, and no tracking endpoint exists. Do not switch
> customer tracking on.

Corrections to the earlier plan:

| It said                                                   | Now                                                                                                      |
| --------------------------------------------------------- | -------------------------------------------------------------------------------------------------------- |
| The worker app sends no position                          | On `integration/milestone-4` it does, while the worker is online, for job offers and arrival checks only |
| Read through `MapsHostApi` and raise the contract version | Proposed: app code uses `Backend`; no contract change                                                    |
| `/customers/me/bookings/{id}/tracking`                    | Proposed: `/bookings/{id}/tracking`, with no position or route                                           |
| Publish worker positions to the customer                  | Blocked on approval, disclosure, consent, withdrawal and policy text                                     |
| Set up Maps keys in the app                               | `integration/milestone-4` already has them                                                               |

Blockers, requirements and open decisions are in sections 1, 2 and 11 of the guide.
