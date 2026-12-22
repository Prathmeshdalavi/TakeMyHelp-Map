import { useCallback, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import type { RouteOption, SelectedPlace, TravelMode } from '@takemyhelp/map-types';
import { computeRoutes } from '@takemyhelp/routing-engine';
import type { MapsError } from '@takemyhelp/map-utils';

export function useDirections({
  apiKey,
  language,
}: {
  apiKey: string;
  language?: string | undefined;
}) {
  const [active, setActive] = useState(false);
  const [origin, setOrigin] = useState<SelectedPlace | null>(null);
  const [destination, setDestination] = useState<SelectedPlace | null>(null);
  const [mode, setMode] = useState<TravelMode>('DRIVE');
  const [selectedId, setSelectedId] = useState<string | null>(null);

  const ready = Boolean(origin && destination);
  const query = useQuery<RouteOption[], MapsError>({
    queryKey: [
      'routes',
      origin?.location.lat.toFixed(5),
      origin?.location.lng.toFixed(5),
      destination?.location.lat.toFixed(5),
      destination?.location.lng.toFixed(5),
      mode,
    ],
    enabled: active && ready,
    staleTime: 60_000,
    retry: (count, error) => error.code === 'network' && count < 2,
    queryFn: ({ signal }) => {
      if (!origin || !destination) throw new Error('Not ready');
      return computeRoutes({
        origin: origin.location,
        destination: destination.location,
        mode,
        apiKey,
        language,
        signal,
      });
    },
  });

  const routes = query.data ?? [];
  const effectiveId = routes.find((r) => r.id === selectedId)?.id ?? routes[0]?.id ?? null;

  const start = useCallback((from: SelectedPlace | null, to: SelectedPlace) => {
    setOrigin(from);
    setDestination(to);
    setSelectedId(null);
    setActive(true);
  }, []);

  const close = useCallback(() => {
    setActive(false);
    setOrigin(null);
    setDestination(null);
    setSelectedId(null);
  }, []);

  const swap = useCallback(() => {
    setOrigin(destination);
    setDestination(origin);
    setSelectedId(null);
  }, [origin, destination]);

  return {
    active,
    origin,
    destination,
    mode,
    routes,
    selectedId: effectiveId,
    loading: query.isFetching,
    error: query.error,
    ready,
    start,
    close,
    swap,
    setOrigin,
    setDestination,
    setMode: (m: TravelMode) => {
      setMode(m);
      setSelectedId(null);
    },
    selectRoute: setSelectedId,
    recalculate: () => void query.refetch(),
  };
}
