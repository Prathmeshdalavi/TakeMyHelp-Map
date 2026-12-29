/** Geographic coordinate in WGS84 degrees. */
export interface LatLng {
  lat: number;
  lng: number;
}

/** Travel modes supported by the Routes API (New). */
export type TravelMode = 'DRIVE' | 'WALK' | 'BICYCLE' | 'TWO_WHEELER' | 'TRANSIT';

export type MapTypeId = 'roadmap' | 'satellite' | 'hybrid' | 'terrain';

/** A place the user searched for or picked on the map. */
export interface SelectedPlace {
  id?: string;
  name?: string;
  address: string;
  location: LatLng;
  source: 'search' | 'map-click' | 'pin-drag' | 'current-location' | 'initial';
}

export interface PlaceSuggestion {
  placeId: string;
  primaryText: string;
  secondaryText: string;
  fullText: string;
}

export interface RouteStep {
  instruction: string;
  distanceMeters: number;
}

export interface RouteOption {
  id: string;
  label: string;
  distanceMeters: number;
  durationSeconds: number;
  /** Decoded route geometry. */
  path: LatLng[];
  steps: RouteStep[];
  summary?: string;
}

/**
 * Raw expert record exactly as returned by `GET /api/v1/customers/me/nearby-experts`.
 * The server contract is owned by the Takemyhelp backend, so it is not narrowed here.
 */
export type RawNearbyExpert = Record<string, unknown>;

/** Display model derived from a raw expert. Only fields present in the response are set. */
export interface ExpertViewModel {
  id: string;
  name: string;
  subtitle?: string;
  distanceKm?: number;
  availability?: 'available' | 'busy' | 'offline';
  availabilityLabel?: string;
  rating?: number;
  avatarUrl?: string;
  raw: RawNearbyExpert;
}

/** A service-area boundary supplied by the host application. */
export type ServiceZone = { id: string; name?: string; muted?: boolean } & (
  | { kind: 'circle'; center: LatLng; radiusKm: number }
  | { kind: 'polygon'; path: LatLng[]; holes?: LatLng[][] }
);
