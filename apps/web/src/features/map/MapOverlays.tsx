import { useMap } from '@vis.gl/react-google-maps';
import { useEffect } from 'react';
import type { LatLng, RouteOption, SelectedPlace } from '@takemyhelp/map-types';

/** Search-radius ring around the selected location. */
export function RadiusCircle({ center, radiusKm }: { center: LatLng; radiusKm: number }) {
  const map = useMap();
  useEffect(() => {
    if (!map) return;
    const circle = new google.maps.Circle({
      map,
      center,
      radius: radiusKm * 1000,
      strokeColor: '#f58220',
      strokeOpacity: 0.55,
      strokeWeight: 1.5,
      fillColor: '#ff7900',
      fillOpacity: 0.07,
      clickable: false,
    });
    return () => circle.setMap(null);
  }, [map, center, radiusKm]);
  return null;
}

/** Selected route is highlighted with a white casing; alternatives are muted. */
export function RoutePolylines({
  routes,
  selectedId,
  onSelect,
}: {
  routes: RouteOption[];
  selectedId: string | null;
  onSelect: (id: string) => void;
}) {
  const map = useMap();
  useEffect(() => {
    if (!map) return;
    const shapes: google.maps.Polyline[] = [];
    const ordered = [...routes].sort(
      (a, b) => Number(a.id === selectedId) - Number(b.id === selectedId),
    );
    for (const r of ordered) {
      const active = r.id === selectedId;
      if (active) {
        shapes.push(
          new google.maps.Polyline({
            map,
            path: r.path,
            strokeColor: '#ffffff',
            strokeWeight: 9,
            strokeOpacity: 1,
            zIndex: 3,
            clickable: false,
          }),
        );
      }
      const line = new google.maps.Polyline({
        map,
        path: r.path,
        strokeColor: active ? '#ff7900' : '#9aa0a6',
        strokeWeight: active ? 5 : 5,
        strokeOpacity: active ? 1 : 0.85,
        zIndex: active ? 4 : 2,
        clickable: !active,
      });
      if (!active) line.addListener('click', () => onSelect(r.id));
      shapes.push(line);
    }
    return () => shapes.forEach((s) => s.setMap(null));
  }, [map, routes, selectedId, onSelect]);
  return null;
}

/** Keeps the camera in sync with selection changes without fighting user gestures. */
export function MapCamera({
  place,
  radiusKm,
  routes,
  selectedRouteId,
  directionsActive,
}: {
  place: SelectedPlace | null;
  radiusKm: number;
  routes: RouteOption[];
  selectedRouteId: string | null;
  directionsActive: boolean;
}) {
  const map = useMap();

  useEffect(() => {
    if (!map || !place || directionsActive) return;
    if (place.source === 'map-click' || place.source === 'pin-drag') {
      map.panTo(place.location);
      return;
    }
    const bounds = new google.maps.Circle({
      center: place.location,
      radius: radiusKm * 1000,
    }).getBounds();
    if (bounds) map.fitBounds(bounds, { top: 90, bottom: 120, left: 24, right: 24 });
    else map.panTo(place.location);
    // Re-fit only when the target place changes, not on every radius tweak.
  }, [map, place?.location.lat, place?.location.lng, directionsActive]);

  useEffect(() => {
    if (!map || !directionsActive) return;
    const route = routes.find((r) => r.id === selectedRouteId) ?? routes[0];
    if (!route || route.path.length === 0) return;
    const bounds = new google.maps.LatLngBounds();
    route.path.forEach((p) => bounds.extend(p));
    map.fitBounds(bounds, { top: 100, bottom: 140, left: 40, right: 40 });
  }, [map, routes, selectedRouteId, directionsActive]);

  return null;
}
