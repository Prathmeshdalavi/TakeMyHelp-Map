import { useQuery } from '@tanstack/react-query';
import { isValidLatLng } from '@takemyhelp/geo-utils';
import type { RouteOption } from '@takemyhelp/map-types';
import type { MapsError } from '@takemyhelp/map-utils';
import { computeRoutes } from '@takemyhelp/routing-engine';
import type { TrackingInfo } from '../../types';

/**
 * Real route (Routes API) from the tracked helper to the destination.
 * The helper position is rounded to ~110 m in the cache key so live updates do not spam billing.
 */
export function useTrackingRoute(
  tracking: TrackingInfo | undefined,
  apiKey: string,
  language?: string,
) {
  const live = tracking && isValidLatLng(tracking.expertLocation) ? tracking.expertLocation : null;
  const destination = tracking?.destination;

  return useQuery<RouteOption[], MapsError>({
    queryKey: [
      'tracking-route',
      live?.lat.toFixed(3),
      live?.lng.toFixed(3),
      destination?.lat.toFixed(5),
      destination?.lng.toFixed(5),
      tracking?.travelMode,
    ],
    enabled: Boolean(live && destination),
    staleTime: 20_000,
    retry: (count, error) => error.code === 'network' && count < 2,
    queryFn: ({ signal }) => {
      if (!live || !destination) throw new Error('No tracking data');
      return computeRoutes({
        origin: live,
        destination,
        mode: tracking?.travelMode ?? 'TWO_WHEELER',
        apiKey,
        language,
        signal,
      });
    },
  });
}
