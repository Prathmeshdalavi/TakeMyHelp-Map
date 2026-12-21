import type { ExpertViewModel, RawNearbyExpert } from '@takemyhelp/map-types';

const pick = (raw: RawNearbyExpert, keys: string[]): unknown => {
  for (const k of keys) if (raw[k] !== undefined && raw[k] !== null && raw[k] !== '') return raw[k];
  return undefined;
};
const str = (v: unknown): string | undefined =>
  typeof v === 'string' && v.trim() ? v.trim() : undefined;
const num = (v: unknown): number | undefined =>
  typeof v === 'number' && Number.isFinite(v) ? v : undefined;

/**
 * Best-effort display adapter. It only surfaces fields that exist in the response and
 * never fabricates values. Replace with `mapExpert` once the API contract is final.
 */
export function defaultMapExpert(raw: RawNearbyExpert): ExpertViewModel {
  const first = str(pick(raw, ['firstName']));
  const last = str(pick(raw, ['lastName']));
  const name =
    str(pick(raw, ['name', 'fullName', 'displayName'])) ??
    ([first, last].filter(Boolean).join(' ') || 'Helper');
  const id = String(pick(raw, ['id', 'expertId', 'userId', 'uuid']) ?? name);

  const distanceKm =
    num(pick(raw, ['distanceKm', 'distanceInKm', 'distance_km'])) ??
    (() => {
      const m = num(pick(raw, ['distanceMeters', 'distanceInMeters']));
      return m === undefined ? undefined : m / 1000;
    })();

  const availabilityRaw = pick(raw, [
    'availability',
    'availabilityStatus',
    'available',
    'isAvailable',
    'status',
  ]);
  let availability: ExpertViewModel['availability'];
  let availabilityLabel: string | undefined;
  if (typeof availabilityRaw === 'boolean') {
    availability = availabilityRaw ? 'available' : 'offline';
    availabilityLabel = availabilityRaw ? 'Available' : 'Unavailable';
  } else if (typeof availabilityRaw === 'string') {
    const v = availabilityRaw.toLowerCase();
    availabilityLabel = availabilityRaw
      .replace(/_/g, ' ')
      .toLowerCase()
      .replace(/^\w/, (c) => c.toUpperCase());
    availability = /(^|_)(available|online|free|active)$/.test(v)
      ? 'available'
      : /busy|engaged|on_job/.test(v)
        ? 'busy'
        : 'offline';
  }

  const subtitle = str(
    pick(raw, ['serviceName', 'category', 'profession', 'skill', 'headline', 'title']),
  );
  const rating = num(pick(raw, ['rating', 'averageRating']));
  const avatarUrl = str(pick(raw, ['avatarUrl', 'profileImageUrl', 'photoUrl', 'imageUrl']));

  return {
    id,
    name,
    raw,
    ...(subtitle ? { subtitle } : {}),
    ...(distanceKm !== undefined ? { distanceKm } : {}),
    ...(availability ? { availability } : {}),
    ...(availabilityLabel ? { availabilityLabel } : {}),
    ...(rating !== undefined ? { rating } : {}),
    ...(avatarUrl ? { avatarUrl } : {}),
  };
}
