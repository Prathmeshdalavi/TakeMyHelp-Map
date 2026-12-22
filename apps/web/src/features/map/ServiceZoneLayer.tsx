import { useMap } from '@vis.gl/react-google-maps';
import { useEffect } from 'react';
import { isValidLatLng } from '@takemyhelp/geo-utils';
import type { ServiceZone } from '@takemyhelp/map-types';

const ACCENT = '#ff7900';

/** Draws host-supplied service areas. The selected zone is emphasised. Invalid zones are skipped. */
export function ServiceZoneLayer({
  zones,
  selectedId,
  onSelect,
}: {
  zones: ServiceZone[];
  selectedId?: string | null | undefined;
  onSelect?: ((zone: ServiceZone) => void) | undefined;
}) {
  const map = useMap();
  useEffect(() => {
    if (!map) return;
    const shapes: Array<google.maps.Circle | google.maps.Polygon> = [];
    for (const zone of zones) {
      const selected = zone.id === selectedId;
      const style = {
        map,
        strokeColor: ACCENT,
        strokeOpacity: selected ? 0.95 : 0.55,
        strokeWeight: selected ? 3 : 1.5,
        fillColor: ACCENT,
        fillOpacity: selected ? 0.16 : 0.06,
        clickable: Boolean(onSelect),
        zIndex: selected ? 2 : 1,
      };
      let shape: google.maps.Circle | google.maps.Polygon | null = null;
      if (zone.kind === 'circle') {
        if (isValidLatLng(zone.center) && zone.radiusKm > 0) {
          shape = new google.maps.Circle({
            ...style,
            center: zone.center,
            radius: zone.radiusKm * 1000,
          });
        }
      } else if (zone.path.length >= 3 && zone.path.every(isValidLatLng)) {
        shape = new google.maps.Polygon({ ...style, paths: zone.path });
      }
      if (!shape) continue;
      if (onSelect) shape.addListener('click', () => onSelect(zone));
      shapes.push(shape);
    }
    return () => shapes.forEach((s) => s.setMap(null));
  }, [map, zones, selectedId, onSelect]);
  return null;
}
