import { useMap } from '@vis.gl/react-google-maps';
import { useState } from 'react';
import type { MapTypeId } from '@takemyhelp/map-types';
import { Icon } from '../../components/Icon';
import { Spinner } from '../../components/ui';
import { MapTypeSelector } from './MapTypeSelector';

export function MapControls({
  onLocate,
  locating,
  onMapTypeChange,
}: {
  onLocate: () => void;
  locating: boolean;
  onMapTypeChange?: (id: MapTypeId) => void;
}) {
  const map = useMap();
  const [mapType, setMapType] = useState<MapTypeId>('roadmap');

  const zoomBy = (delta: number) => map?.setZoom((map.getZoom() ?? 15) + delta);

  return (
    <div className="tmh-controls">
      <MapTypeSelector
        value={mapType}
        onChange={(id) => {
          setMapType(id);
          onMapTypeChange?.(id);
          map?.setMapTypeId(id);
        }}
      />
      <button
        type="button"
        className="tmh-ctrl"
        aria-label="Use my current location"
        onClick={onLocate}
        disabled={locating}
      >
        {locating ? <Spinner small /> : <Icon name="locate" />}
      </button>
      <div className="tmh-ctrl-group">
        <button type="button" className="tmh-ctrl" aria-label="Zoom in" onClick={() => zoomBy(1)}>
          <Icon name="plus" />
        </button>
        <button type="button" className="tmh-ctrl" aria-label="Zoom out" onClick={() => zoomBy(-1)}>
          <Icon name="minus" />
        </button>
      </div>
    </div>
  );
}
