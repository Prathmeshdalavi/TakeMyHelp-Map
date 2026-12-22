# Flutter integration

Independent from the React module. Three small packages, no duplicate apps:

| Package                    | Path        | Purpose                                                                                                                     |
| -------------------------- | ----------- | --------------------------------------------------------------------------------------------------------------------------- |
| `takemyhelp_maps_core`     | `core/`     | `TmhMapView`, camera controller, `LocationService` (permission-aware), polyline decoder, `RouteOverlay`, `LocationThrottle` |
| `takemyhelp_maps_customer` | `customer/` | `CustomerLocationPicker` (pan-to-select), search-radius circle (3 km default, 5 km max)                                     |
| `takemyhelp_maps_worker`   | `worker/`   | `WorkerLocationPublisher`: throttled position stream handed to a host callback                                              |

```bash
cd integrations/flutter/core && flutter test && flutter analyze   # same for customer and worker
```

Use from an app (path dependency until the packages are published):

```yaml
dependencies:
  takemyhelp_maps_customer:
    path: ../takemyhelp-maps/integrations/flutter/customer
```

See [docs/flutter/integration.md](../../docs/flutter/integration.md) for keys and permissions.
