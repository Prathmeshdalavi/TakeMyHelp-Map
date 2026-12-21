import { useMapsLibrary } from '@vis.gl/react-google-maps';
import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { createApiClient } from '@takemyhelp/api-client';
import { isValidLatLng } from '@takemyhelp/geo-utils';
import { clamp } from '@takemyhelp/geo-utils';
import { DEFAULT_RADIUS_KM, MAX_RADIUS_KM, MIN_RADIUS_KM } from '@takemyhelp/map-config';
import type { LatLng, SelectedPlace } from '@takemyhelp/map-types';
import { ResponsiveBottomSheet, type SheetSnap } from '../components/ui';
import { useGeolocation } from '../hooks/useGeolocation';
import { useMediaQuery } from '../hooks/useMediaQuery';
import { useRecentSearches } from '../hooks/useRecentSearches';
import { toMapsError } from '../lib/errors';
import { createGeocodingService } from '../services/geocoding';
import { defaultMapExpert } from '../services/experts';
import { createPlacesService } from '../services/places';
import type { TakemyhelpMapsProps } from '../types';
import { DirectionsPanel } from './directions/DirectionsPanel';
import { useDirections } from './directions/useDirections';
import { LocationMarker } from './map/LocationMarker';
import { LocationPicker } from './map/LocationPicker';
import { MapCanvas } from './map/MapCanvas';
import { MapControls } from './map/MapControls';
import { MarkerCluster, type MappedWorker } from './map/MarkerCluster';
import { MapCamera, RadiusCircle, RoutePolylines } from './map/MapOverlays';
import { NearbyWorkersPanel } from './nearby/NearbyWorkersPanel';
import { useNearbyExperts } from './nearby/useNearbyExperts';
import { PlaceDetailsCard } from './place/PlaceDetailsCard';
import { SearchBar } from './search/SearchBar';

export function MapsExperience(props: TakemyhelpMapsProps) {
  const {
    googleMapsApiKey,
    mapId,
    apiBaseUrl,
    getAuthToken,
    initialLocation,
    initialAddressLabel,
    language,
    region,
    resolveExpertLocation,
    mapExpert = defaultMapExpert,
    onLocationChange,
    onExpertSelect,
  } = props;
  const minRadius = MIN_RADIUS_KM;
  const maxRadius = clamp(props.maxRadiusKm ?? MAX_RADIUS_KM, minRadius, MAX_RADIUS_KM);

  const isMobile = !useMediaQuery('(min-width: 768px)');
  const [snap, setSnap] = useState<SheetSnap>('peek');
  const [radiusKm, setRadiusKm] = useState(
    clamp(props.defaultRadiusKm ?? DEFAULT_RADIUS_KM, minRadius, maxRadius),
  );
  const [place, setPlace] = useState<SelectedPlace | null>(() =>
    isValidLatLng(initialLocation)
      ? { address: initialAddressLabel ?? '', location: initialLocation, source: 'initial' }
      : null,
  );
  const [resolving, setResolving] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);

  const placesLib = useMapsLibrary('places');
  const geocodingLib = useMapsLibrary('geocoding');
  const places = useMemo(
    () =>
      placesLib
        ? createPlacesService(placesLib, {
            ...(region ? { region } : {}),
            ...(language ? { language } : {}),
          })
        : null,
    [placesLib, region, language],
  );
  const geocoder = useMemo(
    () => (geocodingLib ? createGeocodingService(geocodingLib, language) : null),
    [geocodingLib, language],
  );

  const tokenRef = useRef(getAuthToken);
  tokenRef.current = getAuthToken;
  const client = useMemo(
    () =>
      apiBaseUrl
        ? createApiClient({ baseUrl: apiBaseUrl, getAuthToken: () => tokenRef.current?.() })
        : null,
    [apiBaseUrl],
  );

  const geo = useGeolocation();
  const recents = useRecentSearches();
  const directions = useDirections({ apiKey: googleMapsApiKey, language });
  const nearby = useNearbyExperts({
    client,
    location: place?.location ?? null,
    radiusKm,
    mapExpert,
  });

  const flash = useCallback((message: string) => setNotice(message), []);
  useEffect(() => {
    if (!notice) return;
    const id = setTimeout(() => setNotice(null), 6000);
    return () => clearTimeout(id);
  }, [notice]);

  const emit = useRef(onLocationChange);
  emit.current = onLocationChange;

  const commit = useCallback((next: SelectedPlace) => {
    setPlace(next);
    if (next.address) emit.current?.(next);
  }, []);

  /** Reverse-geocodes a raw coordinate (map click, pin drag, GPS) into a selected place. */
  const pick = useCallback(
    async (location: LatLng, source: SelectedPlace['source']) => {
      if (!isValidLatLng(location)) return flash('Those coordinates are not valid.');
      setPlace({ address: '', location, source });
      if (!geocoder) return;
      setResolving(true);
      try {
        const resolved = await geocoder.reverse(location, source);
        commit(resolved);
        if (source !== 'initial') recents.add(resolved);
      } catch (error) {
        const fallback = `${location.lat.toFixed(5)}, ${location.lng.toFixed(5)}`;
        commit({ address: fallback, location, source });
        flash(toMapsError(error).message);
      } finally {
        setResolving(false);
      }
    },
    [geocoder, commit, flash, recents],
  );

  // Resolve the host-supplied start location into an address once the geocoder is ready.
  const initialResolved = useRef(false);
  useEffect(() => {
    if (
      initialResolved.current ||
      !geocoder ||
      !place ||
      place.source !== 'initial' ||
      place.address
    )
      return;
    initialResolved.current = true;
    void pick(place.location, 'initial');
  }, [geocoder, place, pick]);

  const locate = useCallback(async () => {
    try {
      const here = await geo.locate();
      await pick(here, 'current-location');
    } catch (error) {
      flash(toMapsError(error).message);
    }
  }, [geo, pick, flash]);

  const selectFromSearch = useCallback(
    (selected: SelectedPlace) => {
      commit(selected);
      recents.add(selected);
      setSnap('half');
    },
    [commit, recents],
  );

  const startDirections = useCallback(() => {
    if (!place) return;
    const origin: SelectedPlace | null = geo.position
      ? {
          address: 'Your location',
          location: { lat: geo.position.lat, lng: geo.position.lng },
          source: 'current-location',
        }
      : null;
    directions.start(origin, place);
    setSnap('full');
  }, [place, geo.position, directions]);

  const useCurrentAsOrigin = useCallback(async () => {
    try {
      const here = await geo.locate();
      directions.setOrigin({
        address: 'Your location',
        location: here,
        source: 'current-location',
      });
    } catch (error) {
      flash(toMapsError(error).message);
    }
  }, [geo, directions, flash]);

  const workers = useMemo<MappedWorker[]>(() => {
    if (!resolveExpertLocation) return [];
    return nearby.experts.flatMap((expert) => {
      const position = resolveExpertLocation(expert.raw);
      return isValidLatLng(position) ? [{ expert, position }] : [];
    });
  }, [nearby.experts, resolveExpertLocation]);

  const selectExpert = useCallback(
    (e: Parameters<NonNullable<typeof onExpertSelect>>[0]) => onExpertSelect?.(e),
    [onExpertSelect],
  );

  const exploring = !directions.active;
  const mapCenter = place?.location ?? initialLocation;

  return (
    <>
      <MapCanvas mapId={mapId} center={mapCenter}>
        <MapCamera
          place={place}
          radiusKm={radiusKm}
          routes={directions.routes}
          selectedRouteId={directions.selectedId}
          directionsActive={directions.active}
        />
        {exploring ? (
          <>
            <LocationPicker place={place} onPick={(loc, source) => void pick(loc, source)} />
            {place ? <RadiusCircle center={place.location} radiusKm={radiusKm} /> : null}
            <MarkerCluster workers={workers} onSelect={selectExpert} />
          </>
        ) : (
          <>
            {directions.origin ? (
              <LocationMarker position={directions.origin.location} tone="dark" label="Start" />
            ) : null}
            {directions.destination ? (
              <LocationMarker position={directions.destination.location} label="Destination" />
            ) : null}
            <RoutePolylines
              routes={directions.routes}
              selectedId={directions.selectedId}
              onSelect={directions.selectRoute}
            />
          </>
        )}
      </MapCanvas>

      <MapControls onLocate={() => void locate()} locating={geo.status === 'locating'} />

      <div className="tmh-ui">
        {exploring ? (
          <div className="tmh-searchwrap">
            <SearchBar
              variant="floating"
              ariaLabel="Search for a location"
              places={places}
              recent={recents.recent}
              displayValue={place?.address}
              bias={place?.location}
              onSelect={selectFromSearch}
              onClear={() => setPlace(null)}
              onUseCurrent={() => void locate()}
              onClearRecent={recents.clear}
              onError={flash}
            />
          </div>
        ) : null}

        <ResponsiveBottomSheet
          isMobile={isMobile}
          snap={snap}
          onSnapChange={setSnap}
          label={exploring ? 'Selected location and nearby helpers' : 'Directions'}
        >
          {exploring ? (
            <>
              {place ? (
                <PlaceDetailsCard
                  place={place}
                  resolving={resolving}
                  onDirections={startDirections}
                  onClear={() => setPlace(null)}
                />
              ) : null}
              <NearbyWorkersPanel
                configured={Boolean(client)}
                hasLocation={Boolean(place)}
                loading={nearby.isFetching}
                error={nearby.error}
                experts={nearby.experts}
                radiusKm={radiusKm}
                minRadiusKm={minRadius}
                maxRadiusKm={maxRadius}
                onRadiusChange={setRadiusKm}
                onRetry={() => void nearby.refetch()}
                onSelect={selectExpert}
              />
            </>
          ) : (
            <DirectionsPanel
              places={places}
              recent={recents.recent}
              bias={place?.location}
              origin={directions.origin}
              destination={directions.destination}
              mode={directions.mode}
              routes={directions.routes}
              selectedId={directions.selectedId}
              loading={directions.loading}
              error={directions.error}
              onOriginChange={directions.setOrigin}
              onDestinationChange={directions.setDestination}
              onUseCurrentOrigin={() => void useCurrentAsOrigin()}
              onModeChange={directions.setMode}
              onSwap={directions.swap}
              onSelectRoute={directions.selectRoute}
              onRecalculate={directions.recalculate}
              onClose={directions.close}
            />
          )}
        </ResponsiveBottomSheet>
      </div>

      {notice ? (
        <div className="tmh-toast" role="status">
          {notice}
        </div>
      ) : null}
    </>
  );
}
