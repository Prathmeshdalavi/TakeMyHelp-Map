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

/** Rings of a GeoJSON Polygon string (longitude first). Null when missing or malformed. */
export function parsePolygon(geojson: string | null | undefined): MapPoint[][] | null {
  if (!geojson) return null;
  try {
    const parsed = JSON.parse(geojson) as { type?: unknown; coordinates?: unknown };
    if (parsed.type !== 'Polygon' || !Array.isArray(parsed.coordinates)) return null;
    const rings = parsed.coordinates.map((ring) =>
      (ring as unknown[]).map((pair) => {
        const [lng, lat] = pair as [number, number];
        return { lat, lng };
      }),
    );
    return rings.length > 0 && rings.every((r) => r.length >= 3 && r.every(isValidLatLng))
      ? rings
      : null;
  } catch {
    return null;
  }
}

/** A drawn boundary replaces the circle, matching the backend's rule. */
export function toServiceZone(zone: ZoneShape): ServiceZone {
  const base = { id: zone.id, name: zone.name, muted: !zone.active };
  const rings = parsePolygon(zone.boundaryGeoJson);
  if (rings) {
    const [path = [], ...holes] = rings;
    return { ...base, kind: 'polygon', path, holes };
  }
  return { ...base, kind: 'circle', center: toPoint(zone), radiusKm: zone.radiusKm };
}
