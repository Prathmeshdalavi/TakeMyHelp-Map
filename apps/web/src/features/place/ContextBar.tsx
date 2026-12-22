import { formatDistance, formatDuration } from '@takemyhelp/geo-utils';
import type { RouteOption, SelectedPlace } from '@takemyhelp/map-types';
import { Icon } from '../../components/Icon';

/** Desktop-only bottom strip: the selected location, or the active route's distance and ETA. */
export function ContextBar({
  place,
  route,
  routeLabel,
  collapsed,
  alwaysVisible,
}: {
  place: SelectedPlace | null;
  route?: RouteOption | null | undefined;
  routeLabel?: string | undefined;
  collapsed: boolean;
  /** Also show on small screens (used when no bottom sheet is present). */
  alwaysVisible?: boolean;
}) {
  if (route) {
    return (
      <div
        className="tmh-contextbar tmh-card"
        data-collapsed={collapsed || undefined}
        data-always={alwaysVisible || undefined}
        role="status"
      >
        <span className="tmh-contextbar__icon">
          <Icon name="directions" size={18} />
        </span>
        <div className="tmh-contextbar__text">
          <strong>
            {formatDuration(route.durationSeconds)} · {formatDistance(route.distanceMeters)}
          </strong>
          {routeLabel ? <small>{routeLabel}</small> : null}
        </div>
      </div>
    );
  }
  if (!place || !place.address) return null;
  return (
    <div
      className="tmh-contextbar tmh-card"
      data-collapsed={collapsed || undefined}
      data-always={alwaysVisible || undefined}
      role="status"
    >
      <span className="tmh-contextbar__icon">
        <Icon name="pin" size={18} />
      </span>
      <div className="tmh-contextbar__text">
        <strong>{place.name ?? place.address.split(',')[0]}</strong>
        <small>{place.address}</small>
      </div>
      <span className="tmh-contextbar__coords">
        {place.location.lat.toFixed(5)}, {place.location.lng.toFixed(5)}
      </span>
    </div>
  );
}
