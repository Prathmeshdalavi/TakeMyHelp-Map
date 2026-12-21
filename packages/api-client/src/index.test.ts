import { describe, expect, it, vi } from 'vitest';
import { ApiError, createApiClient, extractExpertList } from './index';

const ok = (body: unknown) => Promise.resolve(new Response(JSON.stringify(body), { status: 200 }));

describe('extractExpertList', () => {
  it('handles arrays and envelopes', () => {
    expect(extractExpertList([{ id: 1 }])).toHaveLength(1);
    expect(extractExpertList({ data: [{ id: 1 }, { id: 2 }] })).toHaveLength(2);
    expect(extractExpertList({ data: { content: [{ id: 1 }] } })).toHaveLength(1);
    expect(extractExpertList({ message: 'none' })).toEqual([]);
    expect(extractExpertList(null)).toEqual([]);
  });
});

describe('createApiClient.getNearbyExperts', () => {
  const location = { lat: 19.1, lng: 72.9 };

  it('calls the endpoint with params and bearer token', async () => {
    const fetchImpl = vi.fn(() => ok([{ id: 'a' }]));
    const client = createApiClient({
      baseUrl: 'http://api.test/',
      getAuthToken: () => 'tkn',
      fetchImpl,
    });
    const result = await client.getNearbyExperts({ location, radiusKm: 3 });
    expect(result).toEqual([{ id: 'a' }]);
    const [url, init] = fetchImpl.mock.calls[0] as unknown as [string, RequestInit];
    expect(url).toContain('http://api.test/api/v1/customers/me/nearby-experts?');
    expect(url).toContain('radiusKm=3');
    expect((init.headers as Record<string, string>).Authorization).toBe('Bearer tkn');
  });

  it('maps 401 to an auth error', async () => {
    const client = createApiClient({
      baseUrl: 'http://api.test',
      fetchImpl: () => Promise.resolve(new Response('', { status: 401 })),
    });
    await expect(client.getNearbyExperts({ location, radiusKm: 3 })).rejects.toMatchObject({
      kind: 'auth',
      status: 401,
    });
  });

  it('maps 500 to an http error', async () => {
    const client = createApiClient({
      baseUrl: 'http://api.test',
      fetchImpl: () => Promise.resolve(new Response('', { status: 500 })),
    });
    await expect(client.getNearbyExperts({ location, radiusKm: 3 })).rejects.toMatchObject({
      kind: 'http',
    });
  });

  it('maps network failures', async () => {
    const client = createApiClient({
      baseUrl: 'http://api.test',
      fetchImpl: () => Promise.reject(new TypeError('x')),
    });
    const error = await client.getNearbyExperts({ location, radiusKm: 3 }).catch((e: unknown) => e);
    expect(error).toBeInstanceOf(ApiError);
    expect((error as ApiError).kind).toBe('network');
  });

  it('reports invalid JSON as parse error', async () => {
    const client = createApiClient({
      baseUrl: 'http://api.test',
      fetchImpl: () => Promise.resolve(new Response('<html>', { status: 200 })),
    });
    await expect(client.getNearbyExperts({ location, radiusKm: 3 })).rejects.toMatchObject({
      kind: 'parse',
    });
  });
});
