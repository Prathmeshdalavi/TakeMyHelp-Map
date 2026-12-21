import { TRAVEL_MODES } from '@takemyhelp/map-config';
import type { LatLng, RouteOption, SelectedPlace, TravelMode } from '@takemyhelp/map-types';
import { Icon, type IconName } from '../../components/Icon';
import { ErrorState } from '../../components/ui';
import type { PlacesService } from '../../services/places';
import { SearchBar } from '../search/SearchBar';
import { RouteSelector } from './RouteSelector';

const MODE_ICON: Record<TravelMode, IconName> = {
  DRIVE: 'car',
  TWO_WHEELER: 'bike',
  WALK: 'walk',
  BICYCLE: 'bike',
  TRANSIT: 'transit',
};

interface Props {
  places: PlacesService | null;
  recent: SelectedPlace[];
  bias?: LatLng | undefined;
  origin: SelectedPlace | null;
  destination: SelectedPlace | null;
  mode: TravelMode;
  routes: RouteOption[];
  selectedId: string | null;
  loading: boolean;
  error: Error | null;
  onOriginChange: (p: SelectedPlace | null) => void;
  onDestinationChange: (p: SelectedPlace | null) => void;
  onUseCurrentOrigin: () => void;
  onModeChange: (m: TravelMode) => void;
  onSwap: () => void;
  onSelectRoute: (id: string) => void;
  onRecalculate: () => void;
  onClose: () => void;
}

export function DirectionsPanel(p: Props) {
  return (
    <div className="tmh-directions">
      <header className="tmh-directions__head">
        <h2>Directions</h2>
        <button
          type="button"
          className="tmh-icon-btn"
          aria-label="Close directions"
          onClick={p.onClose}
        >
          <Icon name="close" size={18} />
        </button>
      </header>

      <div className="tmh-modes" role="radiogroup" aria-label="Travel mode">
        {TRAVEL_MODES.map(({ mode, label }) => (
          <button
            key={mode}
            type="button"
            role="radio"
            aria-checked={p.mode === mode}
            aria-label={label}
            title={label}
            data-active={p.mode === mode || undefined}
            onClick={() => p.onModeChange(mode)}
          >
            <Icon name={MODE_ICON[mode]} size={18} />
            <span>{label}</span>
          </button>
        ))}
      </div>

      <div className="tmh-endpoints">
        <div className="tmh-endpoints__fields">
          <SearchBar
            variant="field"
            ariaLabel="Starting point"
            placeholder="Choose starting point"
            places={p.places}
            recent={p.recent}
            bias={p.bias}
            displayValue={p.origin?.address}
            onSelect={p.onOriginChange}
            onClear={() => p.onOriginChange(null)}
            onUseCurrent={p.onUseCurrentOrigin}
          />
          <SearchBar
            variant="field"
            ariaLabel="Destination"
            placeholder="Choose destination"
            places={p.places}
            recent={p.recent}
            bias={p.bias}
            displayValue={p.destination?.address}
            onSelect={p.onDestinationChange}
            onClear={() => p.onDestinationChange(null)}
          />
        </div>
        <button
          type="button"
          className="tmh-icon-btn"
          aria-label="Swap start and destination"
          onClick={p.onSwap}
        >
          <Icon name="swap" size={20} style={{ transform: 'rotate(90deg)' }} />
        </button>
      </div>

      {p.loading ? (
        <div className="tmh-skeletons" aria-label="Finding routes">
          <div className="tmh-skeleton tmh-skeleton--route" />
          <div className="tmh-skeleton tmh-skeleton--route" />
        </div>
      ) : p.error ? (
        <ErrorState
          compact
          title="Couldn't find a route"
          message={p.error.message}
          onRetry={p.onRecalculate}
          retryLabel="Recalculate"
        />
      ) : p.routes.length > 0 ? (
        <>
          <RouteSelector routes={p.routes} selectedId={p.selectedId} onSelect={p.onSelectRoute} />
          <button
            type="button"
            className="tmh-btn tmh-btn--ghost tmh-btn--block"
            onClick={p.onRecalculate}
          >
            Recalculate route
          </button>
        </>
      ) : (
        <p className="tmh-muted tmh-directions__hint">
          Choose a starting point and destination to see routes.
        </p>
      )}
    </div>
  );
}
