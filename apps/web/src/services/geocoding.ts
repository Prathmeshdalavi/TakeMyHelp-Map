import type { LatLng, SelectedPlace } from '@takemyhelp/map-types';
import { isValidLatLng } from '@takemyhelp/geo-utils';
import { MapsError } from '../lib/errors';

export function createGeocodingService(geocoding: google.maps.GeocodingLibrary, language?: string) {
  const geocoder = new geocoding.Geocoder();

  async function reverse(
    location: LatLng,
    source: SelectedPlace['source'],
  ): Promise<SelectedPlace> {
    if (!isValidLatLng(location)) throw new MapsError('invalid-coordinates', 'Invalid coordinates');
    try {
      const { results } = await geocoder.geocode({ location, ...(language ? { language } : {}) });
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

  return { reverse };
}

export type GeocodingService = ReturnType<typeof createGeocodingService>;
