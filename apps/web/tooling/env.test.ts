import { describe, expect, it } from 'vitest';
import { validateBuildEnv } from './env';

const good = {
  VITE_GOOGLE_MAPS_BROWSER_KEY: 'AIza-test-only',
  VITE_GOOGLE_MAPS_MAP_ID: 'test-map-id',
};
const errorsFor = (extra: Record<string, string>) =>
  validateBuildEnv({ ...good, ...extra }).errors.join(' ');

describe('validateBuildEnv', () => {
  it('accepts a key and a Map ID', () => {
    expect(validateBuildEnv(good)).toEqual({ errors: [], warnings: [] });
  });

  it('requires both, and rejects placeholders and the demo Map ID', () => {
    expect(validateBuildEnv({}).errors).toHaveLength(2);
    expect(errorsFor({ VITE_GOOGLE_MAPS_BROWSER_KEY: 'your-key-here' })).toContain('BROWSER_KEY');
    expect(errorsFor({ VITE_GOOGLE_MAPS_MAP_ID: '<map id>' })).toContain('MAP_ID');
    expect(errorsFor({ VITE_GOOGLE_MAPS_MAP_ID: 'DEMO_MAP_ID' })).toContain('testing only');
  });

  it('refuses secrets in browser variables without printing them', () => {
    const report = errorsFor({ VITE_GOOGLE_MAPS_SERVER_KEY: 'super-secret-value' });
    expect(report).toContain('VITE_GOOGLE_MAPS_SERVER_KEY');
    expect(report).not.toContain('super-secret-value');
    expect(errorsFor({ VITE_DEV_AUTH_TOKEN: 'abc' })).toContain('VITE_DEV_AUTH_TOKEN');
    expect(errorsFor({ GOOGLE_MAPS_SERVER_KEY: good.VITE_GOOGLE_MAPS_BROWSER_KEY })).toContain(
      'server key',
    );
  });

  it('only warns about an unusual key format', () => {
    const report = validateBuildEnv({ ...good, VITE_GOOGLE_MAPS_BROWSER_KEY: 'ci-build-only' });
    expect(report.errors).toEqual([]);
    expect(report.warnings).toHaveLength(1);
  });
});
