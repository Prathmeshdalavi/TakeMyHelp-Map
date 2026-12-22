import { afterEach, describe, expect, it } from 'vitest';
import { createGeocodingService, getCurrentPosition } from './index';

const ll = (lat: number, lng: number) => ({ lat: () => lat, lng: () => lng });

function lib(geocode: (req: unknown) => Promise<unknown>) {
  class Geocoder {
    geocode = geocode;
  }
  return { Geocoder } as unknown as google.maps.GeocodingLibrary;
}

describe('geocoding', () => {
  it('reverse geocodes coordinates to an address', async () => {
    const svc = createGeocodingService(
      lib(() =>
        Promise.resolve({ results: [{ place_id: 'x', formatted_address: '12 Main Rd, Mumbai' }] }),
      ),
    );
    expect(await svc.reverse({ lat: 19, lng: 72 }, 'map-click')).toMatchObject({
      address: '12 Main Rd, Mumbai',
      source: 'map-click',
    });
  });

  it('falls back to coordinates when no result and rejects invalid coordinates', async () => {
    const svc = createGeocodingService(lib(() => Promise.resolve({ results: [] })));
    expect((await svc.reverse({ lat: 19, lng: 72 }, 'pin-drag')).address).toBe(
      '19.00000, 72.00000',
    );
    await expect(svc.reverse({ lat: 91, lng: 0 }, 'pin-drag')).rejects.toMatchObject({
      code: 'invalid-coordinates',
    });
  });

  it('wraps reverse geocoding failures', async () => {
    const svc = createGeocodingService(lib(() => Promise.reject(new Error('OVER_QUERY_LIMIT'))));
    await expect(svc.reverse({ lat: 1, lng: 1 }, 'initial')).rejects.toMatchObject({
      code: 'geocoding',
    });
  });

  it('forward geocodes an address and handles no match', async () => {
    const ok = createGeocodingService(
      lib(() =>
        Promise.resolve({
          results: [
            {
              place_id: 'p',
              formatted_address: 'Powai, Mumbai',
              geometry: { location: ll(19.12, 72.9) },
            },
          ],
        }),
      ),
      { region: 'in' },
    );
    expect(await ok.forward('Powai')).toMatchObject({
      address: 'Powai, Mumbai',
      location: { lat: 19.12, lng: 72.9 },
      source: 'search',
    });
    const none = createGeocodingService(lib(() => Promise.reject(new Error('ZERO_RESULTS'))));
    await expect(none.forward('zzzzzz')).rejects.toThrow('could not find');
    await expect(ok.forward('ab')).rejects.toMatchObject({ code: 'geocoding' });
  });
});

describe('getCurrentPosition', () => {
  const original = navigator.geolocation;
  afterEach(() =>
    Object.defineProperty(navigator, 'geolocation', { value: original, configurable: true }),
  );
  const mock = (impl: (ok: PositionCallback, err: PositionErrorCallback) => void) =>
    Object.defineProperty(navigator, 'geolocation', {
      value: { getCurrentPosition: impl },
      configurable: true,
    });

  it('resolves with a validated fix', async () => {
    mock((ok) =>
      ok({ coords: { latitude: 19, longitude: 72, accuracy: 12 } } as GeolocationPosition),
    );
    expect(await getCurrentPosition()).toEqual({ lat: 19, lng: 72, accuracy: 12 });
  });

  it('maps permission denied, timeout and unavailable', async () => {
    const err = (code: number) =>
      ({
        code,
        PERMISSION_DENIED: 1,
        POSITION_UNAVAILABLE: 2,
        TIMEOUT: 3,
      }) as GeolocationPositionError;
    mock((_ok, bad) => bad(err(1)));
    await expect(getCurrentPosition()).rejects.toMatchObject({ code: 'permission-denied' });
    mock((_ok, bad) => bad(err(3)));
    await expect(getCurrentPosition()).rejects.toMatchObject({ code: 'timeout' });
    mock((_ok, bad) => bad(err(2)));
    await expect(getCurrentPosition()).rejects.toMatchObject({ code: 'position-unavailable' });
  });

  it('rejects impossible coordinates', async () => {
    mock((ok) =>
      ok({ coords: { latitude: 200, longitude: 0, accuracy: 1 } } as GeolocationPosition),
    );
    await expect(getCurrentPosition()).rejects.toMatchObject({ code: 'invalid-coordinates' });
  });

  it('reports unsupported devices', async () => {
    Object.defineProperty(navigator, 'geolocation', { value: undefined, configurable: true });
    delete (navigator as unknown as Record<string, unknown>).geolocation;
    await expect(getCurrentPosition()).rejects.toMatchObject({ code: 'position-unavailable' });
  });
});
