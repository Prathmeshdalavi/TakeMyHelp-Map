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
import { toMapsError } from '@takemyhelp/map-utils';
import { createGeocodingService } from '@takemyhelp/location-engine';
import { defaultMapExpert } from '../services/experts';
import { createPlacesService } from '@takemyhelp/places-engine';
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
import { ContextBar } from './place/ContextBar';
import { MapEvents } from './map/MapEvents';
import { ServiceZoneLayer } from './map/ServiceZoneLayer';
import { LocationHeader } from '../components/LocationHeader';
import { useTrackingRoute } from './map/useTrackingRoute';
import { TrackingLayer } from './map/TrackingLayer';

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
    onRouteSelect,
    onMapEvent,
    serviceZones,
    selectedZoneId,
    onZoneSelect,
  } = props;
  const minRadius = MIN_RADIUS_KM;
  const maxRadius = clamp(props.maxRadiusKm ?? MAX_RADIUS_KM, minRadius, MAX_RADIUS_KM);

  const isMobile = !useMediaQuery('(min-width: 768px)');
  const [snap, setSnap] = useState<SheetSnap>('peek');
  const [collapsed, setCollapsed] = useState(false);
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
    () =>
      geocodingLib
        ? createGeocodingService(geocodingLib, {
            ...(language ? { language } : {}),
            ...(region ? { region } : {}),
          })
        : null,
    [geocodingLib, language, region],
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

  const routeCb = useRef(onRouteSelect);
  routeCb.current = onRouteSelect;
  useEffect(() => {
    if (!directions.active) return;
    routeCb.current?.(directions.routes.find((r) => r.id === directions.selectedId) ?? null);
  }, [directions.active, directions.routes, directions.selectedId]);

  const tracking = props.tracking;
  const trackingRoute = useTrackingRoute(tracking, googleMapsApiKey, language).data?.[0];
  const exploring = !directions.active && !tracking;
  const mapCenter = place?.location ?? initialLocation ?? tracking?.destination;
  const headerLabel =
    place?.source === 'current-location'
      ? 'Current location'
      : (place?.name ?? initialAddressLabel ?? (place ? 'Selected location' : 'Set location'));

  return (
    <>
      <MapCanvas mapId={mapId} center={mapCenter}>
        <MapEvents onEvent={onMapEvent} />
        {serviceZones && serviceZones.length > 0 ? (
          <ServiceZoneLayer
            zones={serviceZones}
            selectedId={selectedZoneId}
            onSelect={onZoneSelect}
          />
        ) : null}
        <MapCamera
          place={tracking ? null : place}
          radiusKm={radiusKm}
          routes={directions.routes}
          selectedRouteId={directions.selectedId}
          directionsActive={directions.active}
        />
        {tracking ? (
          <TrackingLayer tracking={tracking} route={trackingRoute} />
        ) : exploring ? (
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

      <MapControls
        onLocate={() => void locate()}
        locating={geo.status === 'locating'}
        onMapTypeChange={(mapType) => onMapEvent?.({ type: 'maptype', mapType })}
      />

      <div className="tmh-ui">
        {exploring ? (
          <LocationHeader label={headerLabel} address={place?.address} loading={resolving}>
            {(close) => (
              <SearchBar
                variant="floating"
                autoFocus
                ariaLabel="Search for a location"
                places={places}
                recent={recents.recent}
                displayValue={place?.address}
                bias={place?.location}
                onSelect={(selected) => {
                  selectFromSearch(selected);
                  close();
                }}
                onSubmitText={geocoder ? (text) => geocoder.forward(text) : undefined}
                onClear={() => setPlace(null)}
                onUseCurrent={() => {
                  close();
                  void locate();
                }}
                onClearRecent={recents.clear}
                onError={flash}
              />
            )}
          </LocationHeader>
        ) : null}

        {!tracking ? (
          <ResponsiveBottomSheet
            isMobile={isMobile}
            snap={snap}
            onSnapChange={setSnap}
            collapsed={collapsed}
            onCollapsedChange={setCollapsed}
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
        ) : null}
      </div>

      <ContextBar
        place={directions.active || tracking ? null : place}
        route={
          tracking
            ? trackingRoute
            : directions.active
              ? directions.routes.find((r) => r.id === directions.selectedId)
              : null
        }
        routeLabel={
          tracking
            ? (tracking.markerLabel ?? 'Helper on the way')
            : directions.destination
              ? `To ${directions.destination.address}`
              : undefined
        }
        collapsed={collapsed}
        alwaysVisible={Boolean(tracking)}
      />

      {notice ? (
        <div className="tmh-toast" role="status">
          {notice}
        </div>
      ) : null}
    </>
  );
}
