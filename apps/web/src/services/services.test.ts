import { describe, expect, it, vi } from 'vitest';
import { computeRoutes, parseRoutesResponse } from './routes';
import { defaultMapExpert } from './experts';

const A = { lat: 19.0, lng: 72.8 };
const B = { lat: 19.1, lng: 72.9 };

describe('parseRoutesResponse', () => {
  it('maps routes, steps and labels', () => {
    const routes = parseRoutesResponse({
      routes: [
        {
          duration: '600s',
          distanceMeters: 4200,
          description: 'NH48',
          polyline: { encodedPolyline: '_p~iF~ps|U_ulLnnqC' },
          legs: [
            {
              steps: [
                { distanceMeters: 100, navigationInstruction: { instructions: 'Turn left' } },
                { distanceMeters: 5 },
              ],
            },
          ],
        },
        { duration: '700s', distanceMeters: 5000, polyline: { encodedPolyline: '_p~iF~ps|U' } },
        { duration: '9s' },
      ],
    });
    expect(routes).toHaveLength(2);
    expect(routes[0]).toMatchObject({
      label: 'Fastest route',
      durationSeconds: 600,
      summary: 'NH48',
    });
    expect(routes[0]?.steps).toEqual([{ instruction: 'Turn left', distanceMeters: 100 }]);
    expect(routes[1]?.label).toBe('Alternative 1');
  });
});

describe('computeRoutes', () => {
  it('rejects a missing key and invalid coordinates without calling the network', async () => {
    const fetchImpl = vi.fn();
    await expect(
      computeRoutes({ origin: A, destination: B, mode: 'DRIVE', apiKey: '', fetchImpl }),
    ).rejects.toMatchObject({ code: 'missing-key' });
    await expect(
      computeRoutes({
        origin: { lat: 200, lng: 0 },
        destination: B,
        mode: 'DRIVE',
        apiKey: 'k',
        fetchImpl,
      }),
    ).rejects.toMatchObject({ code: 'invalid-coordinates' });
    expect(fetchImpl).not.toHaveBeenCalled();
  });

  it('sends field mask, key header and traffic preference only for motor modes', async () => {
    const fetchImpl = vi.fn(() =>
      Promise.resolve(
        new Response(
          JSON.stringify({
            routes: [{ duration: '60s', polyline: { encodedPolyline: '_p~iF~ps|U' } }],
          }),
        ),
      ),
    );
    await computeRoutes({ origin: A, destination: B, mode: 'WALK', apiKey: 'k', fetchImpl });
    const [, init] = fetchImpl.mock.calls[0] as unknown as [string, RequestInit];
    const headers = init.headers as Record<string, string>;
    expect(headers['X-Goog-Api-Key']).toBe('k');
    expect(headers['X-Goog-FieldMask']).toContain('routes.polyline.encodedPolyline');
    expect(JSON.parse(init.body as string).routingPreference).toBeUndefined();
    await computeRoutes({ origin: A, destination: B, mode: 'DRIVE', apiKey: 'k', fetchImpl });
    const [, init2] = fetchImpl.mock.calls[1] as unknown as [string, RequestInit];
    expect(JSON.parse(init2.body as string).routingPreference).toBe('TRAFFIC_AWARE');
  });

  it('surfaces API errors and empty results', async () => {
    const bad = () =>
      Promise.resolve(
        new Response(JSON.stringify({ error: { message: 'API key not valid' } }), { status: 403 }),
      );
    await expect(
      computeRoutes({ origin: A, destination: B, mode: 'DRIVE', apiKey: 'k', fetchImpl: bad }),
    ).rejects.toThrow('API key not valid');
    const empty = () => Promise.resolve(new Response('{}', { status: 200 }));
    await expect(
      computeRoutes({ origin: A, destination: B, mode: 'DRIVE', apiKey: 'k', fetchImpl: empty }),
    ).rejects.toThrow('No route found');
    const down = () => Promise.reject(new TypeError('offline'));
    await expect(
      computeRoutes({ origin: A, destination: B, mode: 'DRIVE', apiKey: 'k', fetchImpl: down }),
    ).rejects.toMatchObject({ code: 'network' });
  });
});

describe('defaultMapExpert', () => {
  it('only exposes fields present in the response', () => {
    const vm = defaultMapExpert({
      id: 7,
      name: 'Asha',
      distanceMeters: 1500,
      availabilityStatus: 'AVAILABLE',
    });
    expect(vm).toMatchObject({ id: '7', name: 'Asha', distanceKm: 1.5, availability: 'available' });
    expect(vm.rating).toBeUndefined();
    expect(vm.avatarUrl).toBeUndefined();
  });
  it('never invents coordinates', () => {
    expect(JSON.stringify(defaultMapExpert({ id: 1, name: 'X' }))).not.toMatch(/lat|lng/i);
  });
});
