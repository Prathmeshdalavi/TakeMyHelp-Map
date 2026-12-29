import { useMap } from '@vis.gl/react-google-maps';
import { useEffect, useRef } from 'react';
import type { LatLng as MapPoint } from '@takemyhelp/map-types';

/** What Google reports with a click on a shape: which corner or edge handle was hit, if any. */
type ShapeClick = google.maps.MapMouseEvent & { vertex?: number; edge?: number };

/**
 * The outline being drawn: a click adds a corner, a corner or midpoint can be dragged, and a right
 * click on a corner removes it. Uses the editable Polygon of the core maps library; nothing extra
 * is loaded and no Map ID is needed.
 */
export function BoundaryDraft({
  path,
  onChange,
}: {
  path: MapPoint[];
  onChange: (path: MapPoint[]) => void;
}) {
  const map = useMap();
  const report = useRef(onChange);
  report.current = onChange;
  // A new array with the same corners must not rebuild the shape under the user's pointer.
  const signature = JSON.stringify(path);

  useEffect(() => {
    if (!map) return;
    const polygon = new google.maps.Polygon({
      map,
      paths: [path],
      editable: true,
      strokeColor: '#ff7900',
      strokeWeight: 3,
      fillColor: '#ff7900',
      fillOpacity: 0.12,
      zIndex: 3,
    });
    const corners = polygon.getPath();
    const read = () => corners.getArray().map((p) => ({ lat: p.lat(), lng: p.lng() }));
    const changed = () => report.current(read());
    const append = (e: google.maps.MapMouseEvent) => {
      if (e.latLng) report.current([...read(), { lat: e.latLng.lat(), lng: e.latLng.lng() }]);
    };
    const listeners = [
      corners.addListener('set_at', changed),
      corners.addListener('insert_at', changed),
      map.addListener('click', append),
      // A click inside the shape does not reach the map.
      polygon.addListener('click', (e: ShapeClick) => {
        if (e.vertex === undefined && e.edge === undefined) append(e);
      }),
      polygon.addListener('contextmenu', (e: ShapeClick) => {
        if (e.vertex === undefined) return;
        report.current(read().filter((_, i) => i !== e.vertex));
      }),
    ];
    return () => {
      listeners.forEach((l) => l.remove());
      polygon.setMap(null);
    };
  }, [map, signature]);

  return null;
}
