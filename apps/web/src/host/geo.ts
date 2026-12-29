import { isValidLatLng } from '@takemyhelp/geo-utils';
import type { LatLng as MapPoint, ServiceZone } from '@takemyhelp/map-types';
import type { LatLng, ZoneShape } from './contract';

export const toPoint = (value: LatLng): MapPoint => ({ lat: value.latitude, lng: value.longitude });

export const fromPoint = (point: MapPoint): LatLng => ({
  latitude: point.lat,
  longitude: point.lng,
});

/** Accepts "19.076, 72.877" or "19.076 72.877" (latitude first). Returns null for anything else. */
export function parseCoordinates(text: string): MapPoint | null {
  const match = /^\s*(-?\d+(?:\.\d+)?)\s*(?:,|\s)\s*(-?\d+(?:\.\d+)?)\s*$/.exec(text);
  if (!match) return null;
  const point = { lat: Number(match[1]), lng: Number(match[2]) };
  return isValidLatLng(point) ? point : null;
}

/**
 * The parts of a GeoJSON Polygon or MultiPolygon string (longitude first), each as its rings. Null
 * when missing or malformed.
 */
export function parsePolygons(geojson: string | null | undefined): MapPoint[][][] | null {
  if (!geojson) return null;
  try {
    const parsed = JSON.parse(geojson) as { type?: unknown; coordinates?: unknown };
    if (parsed.type !== 'Polygon' && parsed.type !== 'MultiPolygon') return null;
    const parts = (
      parsed.type === 'Polygon' ? [parsed.coordinates] : parsed.coordinates
    ) as unknown[][][];
    const polygons = parts.map((part) =>
      part.map((ring) =>
        ring.map((pair) => {
          const [lng, lat] = pair as [number, number];
          return { lat, lng };
        }),
      ),
    );
    const usable = (rings: MapPoint[][]) =>
      rings.length > 0 && rings.every((r) => r.length >= 3 && r.every(isValidLatLng));
    return polygons.length > 0 && polygons.every(usable) ? polygons : null;
  } catch {
    return null;
  }
}

/**
 * The shapes of one zone, all under its id. A drawn boundary replaces the circle, matching the
 * backend's rule.
 */
export function toServiceZones(zone: ZoneShape): ServiceZone[] {
  const base = { id: zone.id, name: zone.name, muted: !zone.active };
  const polygons = parsePolygons(zone.boundaryGeoJson);
  if (polygons) {
    return polygons.map(([path = [], ...holes]) => ({ ...base, kind: 'polygon', path, holes }));
  }
  return [{ ...base, kind: 'circle', center: toPoint(zone), radiusKm: zone.radiusKm }];
}
