import { useMap } from '@vis.gl/react-google-maps';
import { useCallback, useEffect, useId, useRef, useState, type MutableRefObject } from 'react';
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

/** The apps' own limit: a wider reading could put the point in the wrong area. */
const WORST_ACCURACY_METRES = 500;

/** Close enough to tell one street from the next. */
const STREET_ZOOM = 15;

const samePoint = (a: MapPoint | null, b: MapPoint) =>
  a !== null && Math.abs(a.lat - b.lat) < 1e-7 && Math.abs(a.lng - b.lng) < 1e-7;

/**
 * Keeps the camera on the value. A point that did not come from the map itself (typed, the device
 * position, or set by the host) is also brought to street level, but only while the map is still at
 * the zoom it opened with: a zoom the user chose is never changed.
 */
function FollowValue({
  point,
  chosenOnMap,
}: {
  point: MapPoint | null;
  chosenOnMap: MutableRefObject<MapPoint | null>;
}) {
  const map = useMap();
  const openedAt = useRef<number | undefined>(undefined);
  // Declared first, so the opening zoom is read before anything below can move the camera.
  useEffect(() => {
    openedAt.current = map?.getZoom();
  }, [map]);
  useEffect(() => {
    if (!map || !point) return;
    map.panTo(point);
    const zoom = map.getZoom();
    const fromMap = samePoint(chosenOnMap.current, point);
    chosenOnMap.current = null; // so that the host setting the same point later counts as new
    if (fromMap || zoom !== openedAt.current) return;
    if (zoom !== undefined && zoom < STREET_ZOOM) map.setZoom(STREET_ZOOM);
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
  const mapId = import.meta.env.VITE_GOOGLE_MAPS_MAP_ID?.trim();
  // The pin is an Advanced Marker. Without a Map ID, Google answers one with an error dialog over the map.
  const pin = mapId ? point : null;

  const pick = useCallback(
    (next: MapPoint) => {
      if (disabled) return;
      setProblem(null);
      onChange(fromPoint(next));
    },
    [disabled, onChange],
  );

  /** A click or drag on the map: the user is already looking where they want to be. */
  const chosenOnMap = useRef<MapPoint | null>(null);
  const pickOnMap = useCallback(
    (next: MapPoint) => {
      chosenOnMap.current = next;
      pick(next);
    },
    [pick],
  );

  const goToText = () => {
    const parsed = parseCoordinates(text);
    if (parsed) pick(parsed);
    else setProblem('Enter latitude and longitude, for example 19.0760, 72.8777');
  };

  const useMyLocation = async () => {
    try {
      const fix = await geolocation.locate();
      if (fix.accuracy !== undefined && fix.accuracy > WORST_ACCURACY_METRES) {
        throw new Error('Your location is not exact enough. Click the map instead.');
      }
      pick(fix);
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
        <MapCanvas mapId={mapId} center={point ?? undefined}>
          <FollowValue point={point} chosenOnMap={chosenOnMap} />
          {disabled ? (
            pin ? (
              <LocationMarker position={pin} />
            ) : null
          ) : (
            <ClickToPick
              place={pin ? { address: '', location: pin, source: 'initial' } : null}
              onPick={pickOnMap}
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
      {point && !mapId ? (
        <p className="tmh-host__status" role="note">
          The location is selected, but its marker cannot be displayed without a valid Map ID.
        </p>
      ) : null}
    </MapShell>
  );
}
