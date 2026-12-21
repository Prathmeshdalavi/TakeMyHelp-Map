import { useMemo } from 'react';
import { useQuery } from '@tanstack/react-query';
import type { ApiClient } from '@takemyhelp/api-client';
import { ApiError } from '@takemyhelp/api-client';
import type { ExpertViewModel, LatLng, RawNearbyExpert } from '@takemyhelp/map-types';
import { defaultMapExpert } from '../../services/experts';

export function useNearbyExperts({
  client,
  location,
  radiusKm,
  mapExpert = defaultMapExpert,
}: {
  client: ApiClient | null;
  location: LatLng | null;
  radiusKm: number;
  mapExpert?: (raw: RawNearbyExpert) => ExpertViewModel;
}) {
  const query = useQuery({
    queryKey: ['nearby-experts', location?.lat.toFixed(5), location?.lng.toFixed(5), radiusKm],
    enabled: Boolean(client && location),
    staleTime: 30_000,
    retry: (count, error) =>
      !(error instanceof ApiError && (error.kind === 'auth' || error.kind === 'aborted')) &&
      count < 2,
    queryFn: ({ signal }) => {
      if (!client || !location) throw new Error('Not ready');
      return client.getNearbyExperts({ location, radiusKm, signal });
    },
  });

  const experts = useMemo(
    () => (query.data ?? []).map((raw) => mapExpert(raw)),
    [query.data, mapExpert],
  );
  return { ...query, experts };
}
