import { useCallback, useState } from 'react';
import type { SelectedPlace } from '@takemyhelp/map-types';
import { RECENT_SEARCHES_KEY, RECENT_SEARCHES_LIMIT } from '@takemyhelp/map-config';
import { readJson, writeJson } from '@takemyhelp/map-utils';

export function useRecentSearches() {
  const [recent, setRecent] = useState<SelectedPlace[]>(() =>
    readJson<SelectedPlace[]>(RECENT_SEARCHES_KEY, []),
  );

  const add = useCallback((place: SelectedPlace) => {
    setRecent((prev) => {
      const next = [place, ...prev.filter((p) => p.address !== place.address)].slice(
        0,
        RECENT_SEARCHES_LIMIT,
      );
      writeJson(RECENT_SEARCHES_KEY, next);
      return next;
    });
  }, []);

  const clear = useCallback(() => {
    writeJson(RECENT_SEARCHES_KEY, []);
    setRecent([]);
  }, []);

  return { recent, add, clear };
}
