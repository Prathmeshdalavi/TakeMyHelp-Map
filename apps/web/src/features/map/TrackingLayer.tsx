import { AdvancedMarker, useMap } from '@vis.gl/react-google-maps';
import { useEffect } from 'react';
import { isValidLatLng } from '@takemyhelp/geo-utils';
import type { RouteOption } from '@takemyhelp/map-types';
import { Icon } from '../../components/Icon';
import type { TrackingInfo } from '../../types';
import { LocationMarker } from './LocationMarker';
import { RoutePolylines } from './MapOverlays';

const noop = () => undefined;

/** Draws the tracked helper, the destination and the route between them. Map only. */
export function TrackingLayer({
  tracking,
  route,
}: {
  tracking: TrackingInfo;
  route: RouteOption | undefined;
}) {
  const map = useMap();
  const { expertLocation, destination } = tracking;
  const live = isValidLatLng(expertLocation) ? expertLocation : null;

  useEffect(() => {
    if (!map) return;
    const bounds = new google.maps.LatLngBounds(destination);
    if (route && route.path.length > 0) route.path.forEach((p) => bounds.extend(p));
    else if (live) bounds.extend(live);
    map.fitBounds(bounds, { top: 90, bottom: 150, left: 50, right: 50 });
  }, [map, route, live, destination]);

  return (
    <>
      {route ? <RoutePolylines routes={[route]} selectedId={route.id} onSelect={noop} /> : null}
      {live ? (
        <AdvancedMarker position={live} title={tracking.markerLabel ?? 'Helper'} zIndex={25}>
          <div className="tmh-expert-pin">
            <Icon name="bike" size={18} />
          </div>
        </AdvancedMarker>
      ) : null}
      <LocationMarker position={destination} label="Destination" />
    </>
  );
}
