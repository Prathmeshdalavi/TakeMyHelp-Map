# takemyhelp_maps_host (mirror, do not edit)

A byte-for-byte copy of `mobile/packages/takemyhelp_maps_host` from the main application (`helper-app`,
commit `27d042d`). The main application owns this contract. It is copied here only so that this
repository can build and test on its own; an app that adds the Maps package keeps using **its own**
copy, through `dependency_overrides` (see `../takemyhelp_maps/README.md`).

Check for drift with: `sh flutter/check_host_mirror.sh <path to helper-app>`
