import { useCallback, useState } from 'react';
import type { LatLng } from '@takemyhelp/map-types';
import { isValidLatLng } from '@takemyhelp/geo-utils';
import { MapsError } from '../lib/errors';

export type GeoStatus = 'idle' | 'locating' | 'granted' | 'error';

export function useGeolocation() {
  const [status, setStatus] = useState<GeoStatus>('idle');
  const [error, setError] = useState<MapsError | null>(null);
  const [position, setPosition] = useState<(LatLng & { accuracy: number }) | null>(null);

  const locate = useCallback((): Promise<LatLng> => {
    return new Promise((resolve, reject) => {
      const fail = (err: MapsError) => {
        setStatus('error');
        setError(err);
        reject(err);
      };
      if (!('geolocation' in navigator)) {
        return fail(new MapsError('position-unavailable', 'This device does not support location'));
      }
      setStatus('locating');
      setError(null);
      navigator.geolocation.getCurrentPosition(
        ({ coords }) => {
          const p = { lat: coords.latitude, lng: coords.longitude };
          if (!isValidLatLng(p))
            return fail(new MapsError('invalid-coordinates', 'Received invalid coordinates'));
          setPosition({ ...p, accuracy: coords.accuracy });
          setStatus('granted');
          resolve(p);
        },
        (e) => {
          if (e.code === e.PERMISSION_DENIED) {
            fail(
              new MapsError(
                'permission-denied',
                'Location access is blocked. Allow it in your browser settings.',
              ),
            );
          } else if (e.code === e.TIMEOUT) {
            fail(new MapsError('timeout', 'Finding your location took too long. Try again.'));
          } else {
            fail(new MapsError('position-unavailable', 'Your location is currently unavailable.'));
          }
        },
        { enableHighAccuracy: true, timeout: 12_000, maximumAge: 30_000 },
      );
    });
  }, []);

  return { status, error, position, locate };
}
