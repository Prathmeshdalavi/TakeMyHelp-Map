import type { LatLng, RawNearbyExpert } from '@takemyhelp/map-types';

export type ApiErrorKind = 'network' | 'auth' | 'http' | 'parse' | 'aborted';

export class ApiError extends Error {
  readonly kind: ApiErrorKind;
  readonly status: number | undefined;
  constructor(kind: ApiErrorKind, message: string, status?: number) {
    super(message);
    this.name = 'ApiError';
    this.kind = kind;
    this.status = status;
  }
}

export interface ApiClientOptions {
  /** Origin of the existing Takemyhelp backend, e.g. https://api.example.com */
  baseUrl: string;
  /** Returns the customer's bearer token. Owned by the host app; never stored here. */
  getAuthToken?: () => string | null | undefined | Promise<string | null | undefined>;
  fetchImpl?: typeof fetch;
  timeoutMs?: number;
  /** Query parameter names; override if the backend uses different ones. */
  paramNames?: { lat: string; lng: string; radiusKm: string };
}

export interface NearbyExpertsRequest {
  location: LatLng;
  radiusKm: number;
  signal?: AbortSignal;
}

export const NEARBY_EXPERTS_PATH = '/api/v1/customers/me/nearby-experts';
const LIST_KEYS = ['data', 'content', 'experts', 'items', 'results'] as const;

/** Accepts a bare array or a common envelope and returns the expert list. */
export function extractExpertList(payload: unknown): RawNearbyExpert[] {
  if (Array.isArray(payload)) return payload.filter(isRecord);
  if (isRecord(payload)) {
    for (const key of LIST_KEYS) {
      const value = payload[key];
      if (Array.isArray(value)) return value.filter(isRecord);
      if (isRecord(value)) {
        const nested = extractExpertList(value);
        if (nested.length > 0) return nested;
      }
    }
  }
  return [];
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

export function createApiClient(options: ApiClientOptions) {
  const {
    baseUrl,
    getAuthToken,
    fetchImpl = (...args) => fetch(...args),
    timeoutMs = 10_000,
    paramNames = { lat: 'latitude', lng: 'longitude', radiusKm: 'radiusKm' },
  } = options;
  const root = baseUrl.replace(/\/+$/, '');

  async function getNearbyExperts(req: NearbyExpertsRequest): Promise<RawNearbyExpert[]> {
    const url = new URL(`${root}${NEARBY_EXPERTS_PATH}`, globalThis.location?.origin);
    url.searchParams.set(paramNames.lat, String(req.location.lat));
    url.searchParams.set(paramNames.lng, String(req.location.lng));
    url.searchParams.set(paramNames.radiusKm, String(req.radiusKm));

    const headers: Record<string, string> = { Accept: 'application/json' };
    const token = await getAuthToken?.();
    if (token) headers.Authorization = `Bearer ${token}`;

    const timeout = new AbortController();
    const timer = setTimeout(() => timeout.abort(), timeoutMs);
    const onAbort = () => timeout.abort();
    req.signal?.addEventListener('abort', onAbort);

    let response: Response;
    try {
      response = await fetchImpl(url.toString(), { headers, signal: timeout.signal });
    } catch {
      if (req.signal?.aborted) throw new ApiError('aborted', 'Request cancelled');
      const reason = timeout.signal.aborted ? 'Request timed out' : 'Network error';
      throw new ApiError('network', reason);
    } finally {
      clearTimeout(timer);
      req.signal?.removeEventListener('abort', onAbort);
    }

    if (response.status === 401 || response.status === 403) {
      throw new ApiError('auth', 'You need to sign in to see nearby experts', response.status);
    }
    if (!response.ok) {
      throw new ApiError('http', `Server responded with ${response.status}`, response.status);
    }
    try {
      return extractExpertList(await response.json());
    } catch {
      throw new ApiError('parse', 'Unexpected response from server', response.status);
    }
  }

  return { getNearbyExperts };
}

export type ApiClient = ReturnType<typeof createApiClient>;
