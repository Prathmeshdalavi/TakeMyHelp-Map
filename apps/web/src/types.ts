import type {
  ExpertViewModel,
  LatLng,
  MapTypeId,
  RawNearbyExpert,
  RouteOption,
  SelectedPlace,
  ServiceZone,
  TravelMode,
} from '@takemyhelp/map-types';

/**
 * Map-only tracking of a helper travelling to a destination. The host decides when to show it and
 * owns every card, message and status around it.
 *
 * `expertLocation` must be a position the backend approved for the customer's own assigned job.
 */
export interface TrackingInfo {
  expertLocation?: LatLng | null;
  destination: LatLng;
  /** Accessible name / tooltip of the helper marker. */
  markerLabel?: string;
  travelMode?: TravelMode;
}

/** Low-level map interaction reported to the host. */
export type MapEvent =
  | { type: 'click'; location: LatLng }
  | { type: 'idle'; center: LatLng; zoom: number }
  | { type: 'maptype'; mapType: MapTypeId };

/** Public props of the remotely exposed Maps module. All optional except the browser key. */
export interface TakemyhelpMapsProps {
  /** Browser-restricted Google Maps Platform key (Maps JS, Places New, Routes). */
  googleMapsApiKey: string;
  /** Cloud-styled Map ID. Falls back to Google's development ID. */
  mapId?: string;
  /** Origin of the Takemyhelp backend. Without it the nearby-workers panel is hidden. */
  apiBaseUrl?: string;
  /** Supplies the customer's bearer token. The module never stores credentials. */
  getAuthToken?: () => string | null | undefined | Promise<string | null | undefined>;
  /** Start location, e.g. the customer's saved address. */
  initialLocation?: LatLng;
  initialAddressLabel?: string;
  defaultRadiusKm?: number;
  maxRadiusKm?: number;
  language?: string;
  region?: string;
  /**
   * Privacy gate. Return coordinates ONLY if the backend explicitly supplies
   * safe, approved ones for this expert. By default no worker marker is drawn.
   */
  resolveExpertLocation?: (expert: RawNearbyExpert) => LatLng | null | undefined;
  /** Override how a raw API record is shown. */
  mapExpert?: (expert: RawNearbyExpert) => ExpertViewModel;
  onLocationChange?: (place: SelectedPlace) => void;
  onExpertSelect?: (expert: ExpertViewModel) => void;
  /** Fired when the user picks a route alternative (or when routes first load). */
  onRouteSelect?: (route: RouteOption | null) => void;
  /** Fired for map click, camera idle and map-type change. */
  onMapEvent?: (event: MapEvent) => void;
  /** Service-area boundaries to draw (circles / polygons). Owned by the host. */
  serviceZones?: ServiceZone[];
  selectedZoneId?: string | null;
  onZoneSelect?: (zone: ServiceZone) => void;

  /** When set, the map shows the helper's route to the destination (map only). */
  tracking?: TrackingInfo;
  className?: string;
}
