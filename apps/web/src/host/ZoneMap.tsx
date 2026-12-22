import { useMap } from '@vis.gl/react-google-maps';
import { useCallback, useEffect, useMemo, useRef } from 'react';
import type { LatLng as MapPoint, ServiceZone } from '@takemyhelp/map-types';
import { MapCanvas } from '../features/map/MapCanvas';
import { ServiceZoneLayer } from '../features/map/ServiceZoneLayer';
import '../styles/maps.css';
import '../styles/host.css';
import type { ZoneMapProps } from './contract';
import { toServiceZone } from './geo';
import { MapShell } from './MapShell';

/** Corner points of a zone, enough to frame it on screen. */
function extent(zone: ServiceZone): MapPoint[] {
  if (zone.kind === 'polygon') return zone.path;
  const dLat = zone.radiusKm / 111;
  const dLng = dLat / Math.max(0.1, Math.cos((zone.center.lat * Math.PI) / 180));
  return [
    { lat: zone.center.lat - dLat, lng: zone.center.lng - dLng },
    { lat: zone.center.lat + dLat, lng: zone.center.lng + dLng },
  ];
}

/** Frames the selected zone, or all zones; a click on empty map clears the selection. */
function Framing({ zones, onClear }: { zones: ServiceZone[]; onClear: () => void }) {
  const map = useMap();
  // Refit only when the shapes change, not on every host re-render.
  const signature = JSON.stringify(zones.map(extent));

  useEffect(() => {
    if (!map || zones.length === 0) return;
    const bounds = new google.maps.LatLngBounds();
    zones.flatMap(extent).forEach((p) => bounds.extend(p));
    map.fitBounds(bounds, 40);
  }, [map, signature]);

  useEffect(() => {
    if (!map) return;
    const listener = map.addListener('click', onClear);
    return () => listener.remove();
  }, [map, onClear]);

  return null;
}

/** Exposed as `maps/ZoneMap`. Read-only: the contract offers selection, not editing. */
export default function ZoneMap({
  zones,
  selectedZoneId,
  onSelectZone,
  context,
  onError,
}: ZoneMapProps) {
  const shapes = useMemo(() => zones.map(toServiceZone), [zones]);
  const select = useRef(onSelectZone);
  select.current = onSelectZone;
  const selectZone = useCallback((zone: ServiceZone) => select.current?.(zone.id), []);
  const clear = useCallback(() => select.current?.(null), []);
  const framed = useMemo(() => {
    const selected = shapes.filter((z) => z.id === selectedZoneId);
    return selected.length > 0 ? selected : shapes;
  }, [shapes, selectedZoneId]);

  return (
    <MapShell
      locale={context.locale}
      onError={onError}
      map={
        <MapCanvas mapId={import.meta.env.VITE_GOOGLE_MAPS_MAP_ID}>
          <ServiceZoneLayer zones={shapes} selectedId={selectedZoneId} onSelect={selectZone} />
          <Framing zones={framed} onClear={clear} />
        </MapCanvas>
      }
    >
      {zones.length === 0 ? (
        <p className="tmh-host__status" role="status">
          No service zones to show yet.
        </p>
      ) : (
        // The list is the keyboard and screen-reader route to what the shapes offer by mouse.
        <ul className="tmh-host__zones" aria-label="Service zones">
          {zones.map((zone) => (
            <li key={zone.id}>
              <button
                type="button"
                className="tmh-host__zone"
                aria-pressed={zone.id === selectedZoneId}
                onClick={() => onSelectZone?.(zone.id === selectedZoneId ? null : zone.id)}
              >
                {zone.name}
                <small>
                  {zone.boundaryGeoJson ? 'Drawn boundary' : `${zone.radiusKm} km`}
                  {zone.active ? '' : ' · inactive'}
                </small>
              </button>
            </li>
          ))}
        </ul>
      )}
    </MapShell>
  );
}
