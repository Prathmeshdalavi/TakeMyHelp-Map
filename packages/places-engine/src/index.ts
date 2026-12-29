import type { LatLng, PlaceSuggestion, SelectedPlace } from '@takemyhelp/map-types';
import { isValidLatLng } from '@takemyhelp/geo-utils';
import { MapsError, toMapsError } from '@takemyhelp/map-utils';

type PlacesLib = google.maps.PlacesLibrary;

export function createPlacesService(
  places: PlacesLib,
  opts: { region?: string; language?: string } = {},
) {
  let sessionToken = new places.AutocompleteSessionToken();

  async function suggest(input: string, bias?: LatLng): Promise<PlaceSuggestion[]> {
    const query = input.trim();
    if (!query) return [];
    try {
      const request: google.maps.places.AutocompleteRequest = {
        input: query,
        sessionToken,
        ...(opts.language ? { language: opts.language } : {}),
        ...(opts.region ? { region: opts.region, includedRegionCodes: [opts.region] } : {}),
        ...(bias ? { locationBias: { center: bias, radius: 50_000 } } : {}),
      };
      const { suggestions } =
        await places.AutocompleteSuggestion.fetchAutocompleteSuggestions(request);
      return suggestions.flatMap((s) => {
        const p = s.placePrediction;
        if (!p) return [];
        return [
          {
            placeId: p.placeId,
            primaryText: p.mainText?.text ?? p.text.text,
            secondaryText: p.secondaryText?.text ?? '',
            fullText: p.text.text,
          },
        ];
      });
    } catch (error) {
      throw new MapsError('places', toMapsError(error).message || 'Place search failed');
    }
  }

  /** Resolves a suggestion into a full place and ends the billing session. */
  async function resolve(suggestion: PlaceSuggestion): Promise<SelectedPlace> {
    try {
      const place = new places.Place({ id: suggestion.placeId });
      await place.fetchFields({ fields: ['displayName', 'formattedAddress', 'location'] });
      const loc = place.location;
      const location = loc ? { lat: loc.lat(), lng: loc.lng() } : null;
      if (!isValidLatLng(location))
        throw new MapsError('invalid-coordinates', 'Place has no valid location');
      sessionToken = new places.AutocompleteSessionToken();
      return {
        id: suggestion.placeId,
        name: place.displayName ?? suggestion.primaryText,
        address: place.formattedAddress ?? suggestion.fullText,
        location,
        source: 'search',
      };
    } catch (error) {
      if (error instanceof MapsError) throw error;
      throw new MapsError('places', toMapsError(error).message || 'Could not load place details');
    }
  }

  /** Places API (New) Nearby Search with a field mask (only the fields we render). */
  async function nearby(
    center: LatLng,
    radiusMeters: number,
    includedTypes: string[],
    max = 10,
  ): Promise<SelectedPlace[]> {
    if (!isValidLatLng(center)) throw new MapsError('invalid-coordinates', 'Invalid coordinates');
    try {
      const { places: found } = await places.Place.searchNearby({
        fields: ['id', 'displayName', 'formattedAddress', 'location'],
        locationRestriction: { center, radius: Math.min(50_000, Math.max(1, radiusMeters)) },
        includedPrimaryTypes: includedTypes,
        maxResultCount: Math.min(20, Math.max(1, max)),
      });
      return found.flatMap((p) => {
        const loc = p.location ? { lat: p.location.lat(), lng: p.location.lng() } : null;
        if (!isValidLatLng(loc)) return [];
        return [
          {
            ...(p.id ? { id: p.id } : {}),
            ...(p.displayName ? { name: p.displayName } : {}),
            address: p.formattedAddress ?? '',
            location: loc,
            source: 'search' as const,
          },
        ];
      });
    } catch (error) {
      throw new MapsError('places', toMapsError(error).message || 'Nearby search failed');
    }
  }

  return { suggest, resolve, nearby };
}

export type PlacesService = ReturnType<typeof createPlacesService>;
