import { useMap } from '@vis.gl/react-google-maps';
import { useCallback, useEffect, useMemo, useRef } from 'react';
import type { LatLng as MapPoint, ServiceZone } from '@takemyhelp/map-types';
import { MapCanvas } from '../features/map/MapCanvas';
import { ServiceZoneLayer } from '../features/map/ServiceZoneLayer';
import '../styles/maps.css';
import '../styles/host.css';
import { BoundaryDraft } from './BoundaryDraft';
import type { LatLng, ZoneMapProps } from './contract';
import { fromPoint, toPoint, toServiceZones } from './geo';
import { MapShell, useKeyRejected } from './MapShell';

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
function Framing({ zones, onClear }: { zones: ServiceZone[]; onClear?: (() => void) | undefined }) {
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
    if (!map || !onClear) return;
    const listener = map.addListener('click', onClear);
    return () => listener.remove();
  }, [map, onClear]);

  return null;
}

/**
 * Exposed as `maps/ZoneMap`. Selection, and drawing one outline when the host passes a draft. The
 * host owns the draft and saves it; nothing is written from here.
 */
export default function ZoneMap({
  zones,
  selectedZoneId,
  onSelectZone,
  boundaryDraft,
  onBoundaryDraftChange,
  context,
  onError,
}: ZoneMapProps) {
  const drawing = Boolean(boundaryDraft && onBoundaryDraftChange);
  const corners = useMemo(() => (boundaryDraft ?? []).map(toPoint), [boundaryDraft]);
  // With a refused key there is no map to click.
  const refused = useKeyRejected();
  const draft = (path: readonly LatLng[]) => onBoundaryDraftChange?.([...path]);
  const shapes = useMemo(() => zones.flatMap(toServiceZones), [zones]);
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
          <ServiceZoneLayer
            // While drawing, the draft stands in for the selected zone and clicks add corners.
            zones={
              drawing && corners.length > 0 ? shapes.filter((z) => z.id !== selectedZoneId) : shapes
            }
            selectedId={selectedZoneId}
            onSelect={drawing ? undefined : selectZone}
          />
          <Framing zones={framed} onClear={drawing ? undefined : clear} />
          {drawing && (
            <BoundaryDraft path={corners} onChange={(path) => draft(path.map(fromPoint))} />
          )}
        </MapCanvas>
      }
    >
      {drawing && !refused && (
        <div className="tmh-host__bar">
          <p className="tmh-host__status" role="status">
            {boundaryDraft?.length ?? 0} points. Click the map to add one, drag to move it, right
            click a point to remove it.
          </p>
          <button
            type="button"
            className="tmh-host__button"
            disabled={!boundaryDraft?.length}
            onClick={() => draft((boundaryDraft ?? []).slice(0, -1))}
          >
            Undo last point
          </button>
          <button
            type="button"
            className="tmh-host__button"
            disabled={!boundaryDraft?.length}
            onClick={() => draft([])}
          >
            Clear points
          </button>
        </div>
      )}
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
