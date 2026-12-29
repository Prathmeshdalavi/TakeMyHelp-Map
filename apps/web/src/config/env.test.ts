import { describe, expect, it } from 'vitest';
import { validateEnv } from './env';

// Well formed but not real; assembled here so that no key-shaped literal is committed.
const key = `AIza${'Ab1_-'.repeat(7)}`;

describe('validateEnv', () => {
  it('flags a missing key', () => {
    const r = validateEnv({});
    expect(r.errors.join()).toContain('VITE_GOOGLE_MAPS_BROWSER_KEY is not set.');
    expect(r.env.googleMapsKey).toBe('');
  });
  it('rejects the example placeholder', () => {
    expect(
      validateEnv({ VITE_GOOGLE_MAPS_BROWSER_KEY: 'your-browser-key-here' }).errors,
    ).toHaveLength(1);
  });
  it('accepts a plausible key and warns about a missing map id and API url', () => {
    const r = validateEnv({ VITE_GOOGLE_MAPS_BROWSER_KEY: key });
    expect(r.errors).toEqual([]);
    expect(r.env.googleMapsKey).toBe(key);
    expect(r.warnings.join()).toContain('MAP_ID');
    expect(r.warnings.join()).toContain('API_BASE_URL');
  });
  it('validates the API url', () => {
    expect(
      validateEnv({ VITE_GOOGLE_MAPS_BROWSER_KEY: key, VITE_API_BASE_URL: 'not a url' }).errors,
    ).toHaveLength(1);
    expect(
      validateEnv({ VITE_GOOGLE_MAPS_BROWSER_KEY: key, VITE_API_BASE_URL: 'ftp://x.y' }).errors,
    ).toHaveLength(1);
    expect(
      validateEnv({
        VITE_GOOGLE_MAPS_BROWSER_KEY: key,
        VITE_API_BASE_URL: 'https://api.example.com',
      }).env.apiBaseUrl,
    ).toBe('https://api.example.com');
  });
  it('never allows a dev token in production', () => {
    const raw = { VITE_GOOGLE_MAPS_BROWSER_KEY: key, VITE_DEV_AUTH_TOKEN: 't' };
    expect(validateEnv(raw, { production: true }).errors.join()).toContain('production');
    expect(validateEnv(raw).env.devAuthToken).toBe('t');
  });
  it('keeps development lenient but refuses the same values in production', () => {
    const odd = {
      VITE_GOOGLE_MAPS_BROWSER_KEY: 'AIzaShort',
      VITE_GOOGLE_MAPS_MAP_ID: 'DEMO_MAP_ID',
    };
    const dev = validateEnv(odd);
    expect(dev.errors).toEqual([]);
    expect(dev.env).toMatchObject({ googleMapsKey: 'AIzaShort', mapId: 'DEMO_MAP_ID' });
    const production = validateEnv(odd, { production: true });
    expect(production.errors).toHaveLength(2);
    expect(production.env.googleMapsKey).toBe('');
    expect(production.env.mapId).toBeUndefined();
    expect(production.errors.join()).not.toContain('AIzaShort');
  });
  it('never ships a value with surrounding whitespace in production', () => {
    const raw = {
      VITE_GOOGLE_MAPS_BROWSER_KEY: `${key} `,
      VITE_GOOGLE_MAPS_MAP_ID: ' 4f2a9c1b7d3e8a06',
    };
    const production = validateEnv(raw, { production: true });
    expect(production.errors).toHaveLength(2);
    expect(production.env).toMatchObject({ googleMapsKey: '' });
    expect(production.env.mapId).toBeUndefined();
    const dev = validateEnv(raw);
    expect(dev.errors).toEqual([]);
    expect(dev.env).toMatchObject({ googleMapsKey: key, mapId: '4f2a9c1b7d3e8a06' });
    expect(dev.warnings.join()).toContain('whitespace');
  });
  it('requires a Map ID in production', () => {
    const raw = { VITE_GOOGLE_MAPS_BROWSER_KEY: key };
    expect(validateEnv(raw, { production: true }).errors.join()).toContain('MAP_ID is not set');
  });
});
