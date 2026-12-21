import { ApiError } from '@takemyhelp/api-client';
import { formatDistance } from '@takemyhelp/geo-utils';
import type { ExpertViewModel } from '@takemyhelp/map-types';
import { Icon } from '../../components/Icon';
import { EmptyState, ErrorState } from '../../components/ui';

interface Props {
  configured: boolean;
  hasLocation: boolean;
  loading: boolean;
  error: unknown;
  experts: ExpertViewModel[];
  radiusKm: number;
  minRadiusKm: number;
  maxRadiusKm: number;
  onRadiusChange: (km: number) => void;
  onRetry: () => void;
  onSelect?: (expert: ExpertViewModel) => void;
}

function errorCopy(error: unknown): { title: string; message: string } {
  if (error instanceof ApiError) {
    if (error.kind === 'auth')
      return {
        title: 'Sign in to see nearby helpers',
        message: 'Your session has expired or is missing.',
      };
    if (error.kind === 'network')
      return { title: "Can't reach TakeMyHelp", message: 'Check your connection and try again.' };
    if (error.kind === 'parse')
      return { title: 'Unexpected response', message: 'We could not read the helper list.' };
    return { title: "Couldn't load helpers", message: error.message };
  }
  return { title: "Couldn't load helpers", message: 'Something went wrong. Please try again.' };
}

export function NearbyWorkersPanel({
  configured,
  hasLocation,
  loading,
  error,
  experts,
  radiusKm,
  minRadiusKm,
  maxRadiusKm,
  onRadiusChange,
  onRetry,
  onSelect,
}: Props) {
  const radii: number[] = [];
  for (let r = minRadiusKm; r <= maxRadiusKm; r += 1) radii.push(r);

  if (!configured) {
    return (
      <EmptyState
        title="Nearby helpers unavailable"
        message="Connect this map to the TakeMyHelp API to see helpers around you."
      />
    );
  }

  const copy = error ? errorCopy(error) : null;

  return (
    <div className="tmh-nearby">
      <header className="tmh-nearby__head">
        <div>
          <p className="tmh-eyebrow">
            <span className="tmh-dot" data-on={experts.length > 0 || undefined} />
            {loading
              ? 'Looking for helpers…'
              : error
                ? 'Helpers'
                : `${experts.length} helper${experts.length === 1 ? '' : 's'} nearby`}
          </p>
          <p className="tmh-muted">
            {hasLocation ? `Within ${radiusKm} km of your location` : 'Pick a location to begin'}
          </p>
        </div>
        <div className="tmh-segment" role="radiogroup" aria-label="Search radius">
          {radii.map((r) => (
            <button
              key={r}
              type="button"
              role="radio"
              aria-checked={r === radiusKm}
              data-active={r === radiusKm || undefined}
              onClick={() => onRadiusChange(r)}
            >
              {r} km
            </button>
          ))}
        </div>
      </header>

      {!hasLocation ? (
        <EmptyState
          title="Choose where you need help"
          message="Search an address, tap the map or use your current location."
        />
      ) : loading ? (
        <ul className="tmh-skeletons" aria-label="Loading helpers">
          {[0, 1, 2].map((i) => (
            <li key={i} className="tmh-skeleton">
              <span />
              <div>
                <span />
                <span />
              </div>
            </li>
          ))}
        </ul>
      ) : copy ? (
        <ErrorState compact title={copy.title} message={copy.message} onRetry={onRetry} />
      ) : experts.length === 0 ? (
        <EmptyState
          title={`No helpers within ${radiusKm} km`}
          message={
            radiusKm < maxRadiusKm ? 'Try a wider search area.' : 'Try a different location.'
          }
          action={
            radiusKm < maxRadiusKm ? (
              <button
                type="button"
                className="tmh-btn tmh-btn--ghost"
                onClick={() => onRadiusChange(maxRadiusKm)}
              >
                Search within {maxRadiusKm} km
              </button>
            ) : undefined
          }
        />
      ) : (
        <ul className="tmh-experts">
          {experts.map((expert) => (
            <li key={expert.id}>
              <button type="button" className="tmh-expert" onClick={() => onSelect?.(expert)}>
                <span className="tmh-avatar">
                  {expert.avatarUrl ? (
                    <img src={expert.avatarUrl} alt="" />
                  ) : (
                    expert.name.charAt(0).toUpperCase()
                  )}
                </span>
                <span className="tmh-expert__main">
                  <strong>{expert.name}</strong>
                  {expert.subtitle ? <small>{expert.subtitle}</small> : null}
                  <span className="tmh-expert__meta">
                    {expert.distanceKm !== undefined ? (
                      <span>{formatDistance(expert.distanceKm * 1000)} away</span>
                    ) : null}
                    {expert.rating !== undefined ? (
                      <span className="tmh-rating">
                        <Icon name="star" size={12} /> {expert.rating.toFixed(1)}
                      </span>
                    ) : null}
                  </span>
                </span>
                {expert.availabilityLabel ? (
                  <span className="tmh-badge" data-status={expert.availability}>
                    {expert.availabilityLabel}
                  </span>
                ) : null}
              </button>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
