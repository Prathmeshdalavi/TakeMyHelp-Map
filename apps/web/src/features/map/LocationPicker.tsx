import { useMap } from '@vis.gl/react-google-maps';
import { useEffect } from 'react';
import type { LatLng, SelectedPlace } from '@takemyhelp/map-types';
import { isValidLatLng } from '@takemyhelp/geo-utils';
import { LocationMarker } from './LocationMarker';

/** Click-to-select plus a draggable pin. Reverse geocoding happens in the parent. */
export function LocationPicker({
  place,
  onPick,
}: {
  place: SelectedPlace | null;
  onPick: (location: LatLng, source: 'map-click' | 'pin-drag') => void;
}) {
  const map = useMap();

  useEffect(() => {
    if (!map) return;
    const listener = map.addListener('click', (e: google.maps.MapMouseEvent) => {
      const ll = e.latLng;
      const p = ll ? { lat: ll.lat(), lng: ll.lng() } : null;
      if (isValidLatLng(p)) onPick(p, 'map-click');
    });
    return () => listener.remove();
  }, [map, onPick]);

  if (!place) return null;
  return <LocationMarker position={place.location} onDragEnd={(p) => onPick(p, 'pin-drag')} />;
}
