import type { LatLng, MapTypeId, TravelMode } from '@takemyhelp/map-types';

/** Search radius rules: 3 km by default, expandable to 5 km. */
export const DEFAULT_RADIUS_KM = 3;
export const MAX_RADIUS_KM = 5;
export const MIN_RADIUS_KM = 1;
export const RADIUS_STEP_KM = 1;

/** Neutral fallback camera (centre of India). Used only until a real location is known. */
export const FALLBACK_CENTER: LatLng = { lat: 20.5937, lng: 78.9629 };
export const FALLBACK_ZOOM = 5;
export const LOCATED_ZOOM = 15;

/** Google's documented map ID for development; production should pass its own styled map ID. */
export const DEV_MAP_ID = 'DEMO_MAP_ID';

export const TRAVEL_MODES: ReadonlyArray<{ mode: TravelMode; label: string }> = [
  { mode: 'DRIVE', label: 'Drive' },
  { mode: 'TWO_WHEELER', label: 'Bike' },
  { mode: 'WALK', label: 'Walk' },
  { mode: 'BICYCLE', label: 'Cycle' },
  { mode: 'TRANSIT', label: 'Transit' },
];

export const MAP_TYPES: ReadonlyArray<{ id: MapTypeId; label: string }> = [
  { id: 'roadmap', label: 'Default' },
  { id: 'satellite', label: 'Satellite' },
  { id: 'terrain', label: 'Terrain' },
];

export const RECENT_SEARCHES_KEY = 'tmh-maps:recent-searches';
export const RECENT_SEARCHES_LIMIT = 6;
export const AUTOCOMPLETE_DEBOUNCE_MS = 250;
export const AUTOCOMPLETE_MIN_CHARS = 3;

/** Brand tokens mirrored in CSS custom properties. */
export const BRAND = {
  accent: '#ff7900',
  accentStrong: '#e86e00',
  ink: '#222222',
  success: '#22a06b',
} as const;
