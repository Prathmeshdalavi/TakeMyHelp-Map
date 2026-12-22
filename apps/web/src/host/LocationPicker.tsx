import { useMap } from '@vis.gl/react-google-maps';
import { useCallback, useEffect, useId, useState } from 'react';
import { isValidLatLng } from '@takemyhelp/geo-utils';
import type { LatLng as MapPoint } from '@takemyhelp/map-types';
import { LocationMarker } from '../features/map/LocationMarker';
import { LocationPicker as ClickToPick } from '../features/map/LocationPicker';
import { MapCanvas } from '../features/map/MapCanvas';
import { useGeolocation } from '../hooks/useGeolocation';
import '../styles/maps.css';
import '../styles/host.css';
import type { LocationPickerProps, MapsApiError } from './contract';
import { fromPoint, parseCoordinates, toPoint } from './geo';
import { MapShell } from './MapShell';

type Coverage = { state: 'idle' | 'checking' | 'unknown' } | { state: 'done'; text: string };

interface CoverageResponse {
  serviceable: boolean;
  zone?: { city?: string } | null;
}

/** Which service zone the point falls in, read through the host's own authenticated client. */
function useCoverage(
  point: MapPoint | null,
  host: LocationPickerProps['host'],
  onError: LocationPickerProps['onError'],
): Coverage {
  const [coverage, setCoverage] = useState<Coverage>({ state: 'idle' });
  const lat = point?.lat;
  const lng = point?.lng;

  useEffect(() => {
    if (lat === undefined || lng === undefined) {
      setCoverage({ state: 'idle' });
      return;
    }
    let current = true;
    const query = { latitude: lat, longitude: lng };
    setCoverage({ state: 'checking' });
    host
      .get<CoverageResponse>('/admin/zones/lookup', query)
      // An admin without zone permission can still learn whether the point is served.
      .catch(() => host.get<CoverageResponse>('/zones/check', query))
      .then((result) => {
        if (!current) return;
        const city = result.zone?.city;
        setCoverage({
          state: 'done',
          text: result.serviceable
            ? `Serviceable${city ? ` · ${city}` : ''}`
            : 'Outside the service area',
        });
      })
      .catch((error: MapsApiError) => {
        if (!current) return;
        setCoverage({ state: 'unknown' });
        onError?.(error);
      });
    return () => {
      current = false;
    };
    // onError is deliberately not a dependency: a new callback must not repeat the request.
  }, [lat, lng, host]);

  return coverage;
}

/** Keeps the camera on a value that the host (or the search box) changed. */
function FollowValue({ point }: { point: MapPoint | null }) {
  const map = useMap();
  useEffect(() => {
    if (map && point) map.panTo(point);
  }, [map, point?.lat, point?.lng]);
  return null;
}

/** Exposed as `maps/LocationPicker`. Controlled: the host owns the value. */
export default function LocationPicker({
  value,
  onChange,
  disabled,
  host,
  context,
  onError,
}: LocationPickerProps) {
  const searchId = useId();
  const [text, setText] = useState('');
  const [problem, setProblem] = useState<string | null>(null);
  const geolocation = useGeolocation();

  const candidate = value ? toPoint(value) : null;
  const point = isValidLatLng(candidate) ? candidate : null;
  const coverage = useCoverage(point, host, onError);

  const pick = useCallback(
    (next: MapPoint) => {
      if (disabled) return;
      setProblem(null);
      onChange(fromPoint(next));
    },
    [disabled, onChange],
  );

  const goToText = () => {
    const parsed = parseCoordinates(text);
    if (parsed) pick(parsed);
    else setProblem('Enter latitude and longitude, for example 19.0760, 72.8777');
  };

  const useMyLocation = async () => {
    try {
      pick(await geolocation.locate());
    } catch (error) {
      const message = error instanceof Error ? error.message : 'Your location is unavailable.';
      setProblem(message);
      onError?.({ status: 0, code: 'LOCATION_UNAVAILABLE', message });
    }
  };

  return (
    <MapShell
      locale={context.locale}
      onError={onError}
      map={
        <MapCanvas mapId={import.meta.env.VITE_GOOGLE_MAPS_MAP_ID} center={point ?? undefined}>
          <FollowValue point={point} />
          {disabled ? (
            point ? (
              <LocationMarker position={point} />
            ) : null
          ) : (
            <ClickToPick
              place={point ? { address: '', location: point, source: 'initial' } : null}
              onPick={pick}
            />
          )}
        </MapCanvas>
      }
    >
      <div className="tmh-host__bar">
        <label className="tmh-sr" htmlFor={searchId}>
          Search by coordinates
        </label>
        {/* Not a <form>: the host may place this component inside its own form. */}
        <input
          id={searchId}
          className="tmh-host__input"
          placeholder="Latitude, longitude"
          value={text}
          disabled={disabled}
          aria-invalid={problem ? true : undefined}
          onChange={(e) => setText(e.target.value)}
          onKeyDown={(e) => {
            if (e.key !== 'Enter') return;
            e.preventDefault();
            goToText();
          }}
        />
        <button type="button" className="tmh-host__button" disabled={disabled} onClick={goToText}>
          Go
        </button>
        <button
          type="button"
          className="tmh-host__button"
          disabled={disabled || geolocation.status === 'locating'}
          onClick={() => void useMyLocation()}
        >
          {geolocation.status === 'locating' ? 'Locating…' : 'Use my location'}
        </button>
      </div>
      {problem ? (
        <p className="tmh-host__problem" role="alert">
          {problem}
        </p>
      ) : null}
      <p className="tmh-host__status" role="status">
        {point ? (
          <>
            <strong>
              {point.lat.toFixed(5)}, {point.lng.toFixed(5)}
            </strong>
            {coverage.state === 'checking' ? ' · Checking service area…' : null}
            {coverage.state === 'done' ? ` · ${coverage.text}` : null}
            {coverage.state === 'unknown' ? ' · Service area could not be checked' : null}
          </>
        ) : (
          'No location selected. Click the map or enter coordinates.'
        )}
      </p>
    </MapShell>
  );
}
