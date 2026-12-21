import type {
  ExpertViewModel,
  LatLng,
  RawNearbyExpert,
  SelectedPlace,
} from '@takemyhelp/map-types';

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
  className?: string;
}
