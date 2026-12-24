import { useCallback, useState } from 'react';
import type { LatLng } from '@takemyhelp/map-types';
import { getCurrentPosition, type PositionFix } from '@takemyhelp/location-engine';
import { MapsError, toMapsError } from '@takemyhelp/map-utils';

export type GeoStatus = 'idle' | 'locating' | 'granted' | 'error';

export function useGeolocation() {
  const [status, setStatus] = useState<GeoStatus>('idle');
  const [error, setError] = useState<MapsError | null>(null);
  const [position, setPosition] = useState<PositionFix | null>(null);

  const locate = useCallback(async (): Promise<LatLng & { accuracy?: number }> => {
    setStatus('locating');
    setError(null);
    try {
      const fix = await getCurrentPosition();
      setPosition(fix);
      setStatus('granted');
      return { lat: fix.lat, lng: fix.lng, accuracy: fix.accuracy };
    } catch (e) {
      const err = toMapsError(e, 'position-unavailable');
      setStatus('error');
      setError(err);
      throw err;
    }
  }, []);

  return { status, error, position, locate };
}
