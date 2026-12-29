import { useMap } from '@vis.gl/react-google-maps';
import { useEffect, useRef } from 'react';
import { isValidLatLng } from '@takemyhelp/geo-utils';
import type { MapEvent } from '../../types';

/** Forwards map interactions to the host and removes every listener on unmount. */
export function MapEvents({ onEvent }: { onEvent?: ((event: MapEvent) => void) | undefined }) {
  const map = useMap();
  const handler = useRef(onEvent);
  handler.current = onEvent;

  useEffect(() => {
    if (!map) return;
    const listeners = [
      map.addListener('click', (e: google.maps.MapMouseEvent) => {
        const ll = e.latLng;
        const location = ll ? { lat: ll.lat(), lng: ll.lng() } : null;
        if (isValidLatLng(location)) handler.current?.({ type: 'click', location });
      }),
      map.addListener('idle', () => {
        const c = map.getCenter();
        const center = c ? { lat: c.lat(), lng: c.lng() } : null;
        if (isValidLatLng(center))
          handler.current?.({ type: 'idle', center, zoom: map.getZoom() ?? 0 });
      }),
    ];
    return () => listeners.forEach((l) => l.remove());
  }, [map]);
  return null;
}
