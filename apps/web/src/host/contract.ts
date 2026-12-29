/**
 * Copy of the contract owned by the main application, version 1:
 * helper-app/admin-web/src/features/maps/contract.ts and docs/maps-api-contract.md.
 * The host is the source of truth. Do not extend these types here; change the host first.
 */
export const MAPS_CONTRACT_VERSION = 1;

export interface LatLng {
  latitude: number;
  longitude: number;
}

export interface ZoneShape extends LatLng {
  id: string;
  name: string;
  radiusKm: number;
  active: boolean;
  /** GeoJSON Polygon or MultiPolygon string, longitude first. */
  boundaryGeoJson?: string | null;
}

export interface MapsHostContext {
  contractVersion: number;
  role: string | null;
  permissions: readonly string[];
  locale: string;
}

/** Read-only paths available to the dashboard remote. */
export type MapsReadablePath = '/admin/zones' | '/admin/zones/lookup' | '/zones/check';

export type MapsQuery = Record<string, string | number | boolean>;

export interface MapsHostApi {
  get<T>(path: MapsReadablePath, query?: MapsQuery): Promise<T>;
}

export interface MapsApiError {
  status: number;
  code: string;
  message: string;
}

export interface MapsHostProps {
  host: MapsHostApi;
  context: MapsHostContext;
  onError?: (error: MapsApiError) => void;
}

export interface LocationPickerProps extends MapsHostProps {
  value: LatLng | null;
  onChange: (value: LatLng | null) => void;
  disabled?: boolean;
}

export interface ZoneMapProps extends MapsHostProps {
  zones: readonly ZoneShape[];
  selectedZoneId?: string | null;
  onSelectZone?: (zoneId: string | null) => void;
  /** With onBoundaryDraftChange: the outline being drawn for the selected zone, unclosed. */
  boundaryDraft?: readonly LatLng[] | null;
  onBoundaryDraftChange?: (path: LatLng[]) => void;
}
