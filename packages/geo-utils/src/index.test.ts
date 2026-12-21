import { describe, expect, it } from 'vitest';
import {
  clamp,
  decodePolyline,
  formatDistance,
  formatDuration,
  haversineKm,
  isValidLatLng,
  parseDurationSeconds,
} from './index';

describe('isValidLatLng', () => {
  it('accepts valid coordinates', () =>
    expect(isValidLatLng({ lat: 19.07, lng: 72.87 })).toBe(true));
  it.each([
    null,
    undefined,
    {},
    { lat: 91, lng: 0 },
    { lat: 0, lng: 181 },
    { lat: NaN, lng: 0 },
    { lat: '1', lng: 2 },
  ])('rejects %j', (v) => expect(isValidLatLng(v)).toBe(false));
});

describe('haversineKm', () => {
  it('is zero for identical points', () =>
    expect(haversineKm({ lat: 1, lng: 1 }, { lat: 1, lng: 1 })).toBe(0));
  it('matches a known distance (Mumbai to Pune ≈ 120 km)', () => {
    const d = haversineKm({ lat: 19.076, lng: 72.8777 }, { lat: 18.5204, lng: 73.8567 });
    expect(d).toBeGreaterThan(115);
    expect(d).toBeLessThan(125);
  });
});

describe('formatting', () => {
  it('formats distance', () => {
    expect(formatDistance(420)).toBe('420 m');
    expect(formatDistance(1200)).toBe('1.2 km');
    expect(formatDistance(15400)).toBe('15 km');
    expect(formatDistance(-1)).toBe('');
  });
  it('formats duration', () => {
    expect(formatDuration(20)).toBe('1 min');
    expect(formatDuration(600)).toBe('10 min');
    expect(formatDuration(3600)).toBe('1 hr');
    expect(formatDuration(5400)).toBe('1 hr 30 min');
  });
  it('parses google durations', () => {
    expect(parseDurationSeconds('1234s')).toBe(1234);
    expect(parseDurationSeconds(undefined)).toBe(0);
  });
  it('clamps', () => expect(clamp(9, 1, 5)).toBe(5));
});

describe('decodePolyline', () => {
  it("decodes Google's reference example", () => {
    const pts = decodePolyline('_p~iF~ps|U_ulLnnqC_mqNvxq`@');
    expect(pts).toHaveLength(3);
    expect(pts[0]).toEqual({ lat: 38.5, lng: -120.2 });
    expect(pts[2]).toEqual({ lat: 43.252, lng: -126.453 });
  });
  it('returns [] for empty input', () => expect(decodePolyline('')).toEqual([]));
});
