export type MapsErrorCode =
  | 'missing-key'
  | 'load-failed'
  | 'permission-denied'
  | 'position-unavailable'
  | 'timeout'
  | 'network'
  | 'places'
  | 'geocoding'
  | 'routes'
  | 'invalid-coordinates'
  | 'unknown';

export class MapsError extends Error {
  readonly code: MapsErrorCode;
  constructor(code: MapsErrorCode, message: string) {
    super(message);
    this.name = 'MapsError';
    this.code = code;
  }
}

export function toMapsError(error: unknown, fallback: MapsErrorCode = 'unknown'): MapsError {
  if (error instanceof MapsError) return error;
  if (error instanceof TypeError)
    return new MapsError('network', 'Network problem. Check your connection.');
  const message = error instanceof Error ? error.message : 'Something went wrong';
  return new MapsError(fallback, message);
}

type StorageKind = 'local' | 'session';
const area = (kind: StorageKind): Storage | undefined =>
  kind === 'session' ? globalThis.sessionStorage : globalThis.localStorage;

/** Storage access that never throws (private mode, quota, SSR). */
export function readJson<T>(key: string, fallback: T, kind: StorageKind = 'session'): T {
  try {
    const raw = area(kind)?.getItem(key);
    return raw ? (JSON.parse(raw) as T) : fallback;
  } catch {
    return fallback;
  }
}

export function writeJson(key: string, value: unknown, kind: StorageKind = 'session'): void {
  try {
    area(kind)?.setItem(key, JSON.stringify(value));
  } catch {
    /* ignore */
  }
}
