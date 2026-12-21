import type { SelectedPlace } from '@takemyhelp/map-types';
import { Icon } from '../../components/Icon';
import { Spinner } from '../../components/ui';

export function PlaceDetailsCard({
  place,
  resolving,
  onDirections,
  onClear,
}: {
  place: SelectedPlace;
  resolving?: boolean;
  onDirections: () => void;
  onClear: () => void;
}) {
  const title = place.name ?? place.address.split(',')[0] ?? 'Selected location';
  return (
    <article className="tmh-place" aria-label="Selected location">
      <span className="tmh-place__icon">
        <Icon name="pin" size={18} />
      </span>
      <div className="tmh-place__text">
        <h2>{title}</h2>
        <p>{resolving ? 'Finding address…' : place.address}</p>
        <p className="tmh-place__coords">
          {place.location.lat.toFixed(5)}, {place.location.lng.toFixed(5)}
        </p>
      </div>
      <div className="tmh-place__actions">
        <button
          type="button"
          className="tmh-btn tmh-btn--primary"
          onClick={onDirections}
          disabled={resolving}
        >
          {resolving ? <Spinner small /> : <Icon name="directions" size={17} />}
          Directions
        </button>
        <button
          type="button"
          className="tmh-icon-btn"
          aria-label="Clear selected location"
          onClick={onClear}
        >
          <Icon name="close" size={18} />
        </button>
      </div>
    </article>
  );
}
