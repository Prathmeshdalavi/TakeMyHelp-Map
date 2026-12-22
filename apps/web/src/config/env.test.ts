import { describe, expect, it } from 'vitest';
import { validateEnv } from './env';

describe('validateEnv', () => {
  it('flags a missing key', () => {
    const r = validateEnv({});
    expect(r.errors.join()).toContain('VITE_GOOGLE_MAPS_BROWSER_KEY is not set');
    expect(r.env.googleMapsKey).toBe('');
  });
  it('rejects the example placeholder', () => {
    expect(
      validateEnv({ VITE_GOOGLE_MAPS_BROWSER_KEY: 'your-browser-key-here' }).errors,
    ).toHaveLength(1);
  });
  it('accepts a plausible key and warns about a missing map id and API url', () => {
    const r = validateEnv({ VITE_GOOGLE_MAPS_BROWSER_KEY: 'AIzaFakeKeyForTest' });
    expect(r.errors).toEqual([]);
    expect(r.env.googleMapsKey).toBe('AIzaFakeKeyForTest');
    expect(r.warnings.join()).toContain('MAP_ID');
    expect(r.warnings.join()).toContain('API_BASE_URL');
  });
  it('validates the API url', () => {
    expect(
      validateEnv({ VITE_GOOGLE_MAPS_BROWSER_KEY: 'AIzaX', VITE_API_BASE_URL: 'not a url' }).errors,
    ).toHaveLength(1);
    expect(
      validateEnv({ VITE_GOOGLE_MAPS_BROWSER_KEY: 'AIzaX', VITE_API_BASE_URL: 'ftp://x.y' }).errors,
    ).toHaveLength(1);
    expect(
      validateEnv({
        VITE_GOOGLE_MAPS_BROWSER_KEY: 'AIzaX',
        VITE_API_BASE_URL: 'https://api.example.com',
      }).env.apiBaseUrl,
    ).toBe('https://api.example.com');
  });
  it('never allows a dev token in production', () => {
    const raw = { VITE_GOOGLE_MAPS_BROWSER_KEY: 'AIzaX', VITE_DEV_AUTH_TOKEN: 't' };
    expect(validateEnv(raw, { production: true }).errors.join()).toContain('production');
    expect(validateEnv(raw).env.devAuthToken).toBe('t');
  });
});
