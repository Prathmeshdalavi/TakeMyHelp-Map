import { formatDistance, formatDuration } from '@takemyhelp/geo-utils';
import type { RouteOption } from '@takemyhelp/map-types';

export function RouteSelector({
  routes,
  selectedId,
  onSelect,
}: {
  routes: RouteOption[];
  selectedId: string | null;
  onSelect: (id: string) => void;
}) {
  const fastest = Math.min(...routes.map((r) => r.durationSeconds));
  return (
    <ul className="tmh-routes" role="radiogroup" aria-label="Route options">
      {routes.map((route) => {
        const selected = route.id === selectedId;
        const delta = Math.round((route.durationSeconds - fastest) / 60);
        return (
          <li key={route.id}>
            <button
              type="button"
              role="radio"
              aria-checked={selected}
              className="tmh-route"
              data-active={selected || undefined}
              onClick={() => onSelect(route.id)}
            >
              <span className="tmh-route__time">{formatDuration(route.durationSeconds)}</span>
              <span className="tmh-route__meta">
                {formatDistance(route.distanceMeters)}
                {route.summary ? ` · via ${route.summary}` : ''}
              </span>
              <span className="tmh-route__tag">{delta <= 0 ? 'Fastest' : `+${delta} min`}</span>
            </button>
            {selected && route.steps.length > 0 ? (
              <details className="tmh-steps">
                <summary>{route.steps.length} steps</summary>
                <ol>
                  {route.steps.map((s, i) => (
                    <li key={i}>
                      <span>{s.instruction}</span>
                      {s.distanceMeters > 0 ? (
                        <small>{formatDistance(s.distanceMeters)}</small>
                      ) : null}
                    </li>
                  ))}
                </ol>
              </details>
            ) : null}
          </li>
        );
      })}
    </ul>
  );
}
