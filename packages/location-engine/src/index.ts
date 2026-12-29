import type { LatLng, SelectedPlace } from '@takemyhelp/map-types';
import { isValidLatLng } from '@takemyhelp/geo-utils';
import { MapsError } from '@takemyhelp/map-utils';

export function createGeocodingService(
  geocoding: google.maps.GeocodingLibrary,
  opts: { language?: string; region?: string } = {},
) {
  const geocoder = new geocoding.Geocoder();

  /** Coordinates to a readable address. */
  async function reverse(
    location: LatLng,
    source: SelectedPlace['source'],
  ): Promise<SelectedPlace> {
    if (!isValidLatLng(location)) throw new MapsError('invalid-coordinates', 'Invalid coordinates');
    try {
      const { results } = await geocoder.geocode({
        location,
        ...(opts.language ? { language: opts.language } : {}),
      });
      const best = results[0];
      return {
        ...(best?.place_id ? { id: best.place_id } : {}),
        address:
          best?.formatted_address ?? `${location.lat.toFixed(5)}, ${location.lng.toFixed(5)}`,
        location,
        source,
      };
    } catch {
      throw new MapsError('geocoding', 'Could not look up this address');
    }
  }

  /** Free-text address to coordinates. Use only when Places did not already supply a location. */
  async function forward(address: string): Promise<SelectedPlace> {
    const query = address.trim();
    if (query.length < 3) throw new MapsError('geocoding', 'Enter a longer address');
    let results: google.maps.GeocoderResult[];
    try {
      ({ results } = await geocoder.geocode({
        address: query,
        ...(opts.region ? { region: opts.region } : {}),
        ...(opts.language ? { language: opts.language } : {}),
      }));
    } catch {
      throw new MapsError(
        'geocoding',
        'We could not find that address. Check the spelling or try a landmark.',
      );
    }
    const best = results[0];
    const loc = best?.geometry.location;
    const location = loc ? { lat: loc.lat(), lng: loc.lng() } : null;
    if (!best || !isValidLatLng(location))
      throw new MapsError('geocoding', 'We could not find that address.');
    return {
      ...(best.place_id ? { id: best.place_id } : {}),
      address: best.formatted_address,
      location,
      source: 'search',
    };
  }

  return { reverse, forward };
}

export type GeocodingService = ReturnType<typeof createGeocodingService>;

export type GeoPermissionState = 'granted' | 'denied' | 'prompt' | 'unsupported';

/** Reads the permission state without prompting (where the browser supports it). */
export async function queryLocationPermission(): Promise<GeoPermissionState> {
  try {
    if (!('permissions' in navigator)) return 'unsupported';
    const status = await navigator.permissions.query({ name: 'geolocation' as PermissionName });
    return status.state;
  } catch {
    return 'unsupported';
  }
}

export interface PositionFix extends LatLng {
  accuracy: number;
}

/** Promise wrapper over the Geolocation API with typed, user-readable errors. */
export function getCurrentPosition(
  options: PositionOptions = { enableHighAccuracy: true, timeout: 12_000, maximumAge: 30_000 },
): Promise<PositionFix> {
  return new Promise((resolve, reject) => {
    if (!('geolocation' in navigator)) {
      return reject(new MapsError('position-unavailable', 'This device does not support location'));
    }
    navigator.geolocation.getCurrentPosition(
      ({ coords }) => {
        const fix = { lat: coords.latitude, lng: coords.longitude, accuracy: coords.accuracy };
        if (!isValidLatLng(fix))
          return reject(new MapsError('invalid-coordinates', 'Received invalid coordinates'));
        resolve(fix);
      },
      (e) => {
        if (e.code === e.PERMISSION_DENIED) {
          reject(
            new MapsError(
              'permission-denied',
              'Location access is blocked. Allow it in your browser settings.',
            ),
          );
        } else if (e.code === e.TIMEOUT) {
          reject(new MapsError('timeout', 'Finding your location took too long. Try again.'));
        } else {
          reject(new MapsError('position-unavailable', 'Your location is currently unavailable.'));
        }
      },
      options,
    );
  });
}
