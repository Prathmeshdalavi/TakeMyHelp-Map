import { describe, expect, it } from 'vitest';
import { validateBuildEnv } from './env';

// Well formed but not real; assembled here so that no key-shaped literal is committed.
const KEY = `AIza${'Ab1_-'.repeat(7)}`;
const OTHER_KEY = `AIza${'Cd2-_'.repeat(7)}`;
const good = {
  VITE_GOOGLE_MAPS_BROWSER_KEY: KEY,
  VITE_GOOGLE_MAPS_MAP_ID: '4f2a9c1b7d3e8a06',
};
const errorsFor = (extra: Record<string, string>) =>
  validateBuildEnv({ ...good, ...extra }).errors.join(' ');

describe('validateBuildEnv', () => {
  it('accepts a well-formed key and Map ID', () => {
    expect(validateBuildEnv(good)).toEqual({ errors: [], warnings: [] });
  });

  it('requires both', () => {
    expect(validateBuildEnv({}).errors).toHaveLength(2);
    expect(errorsFor({ VITE_GOOGLE_MAPS_BROWSER_KEY: '' })).toContain('is not set');
  });

  it.each([
    'your-browser-key-here',
    'changeme',
    'replace_me',
    '<key>',
    'xxxx',
    'dummy-not-a-real-key',
    'ci-build-only',
    'DEMO_KEY',
    'AIzaFakeKeyForTest',
    'AIza-too-short',
    `AIza${'x'.repeat(35)}`,
    `${KEY}extra`,
  ])('refuses the browser key %s', (key) => {
    expect(errorsFor({ VITE_GOOGLE_MAPS_BROWSER_KEY: key })).toContain('BROWSER_KEY');
  });

  it.each([
    'DEMO_MAP_ID',
    'demo-map',
    'ci-build-only',
    '<map id>',
    'your-map-id-here',
    'test-map-id',
    'placeholder',
    'abc',
    'has spaces in it',
  ])('refuses the Map ID %s', (mapId) => {
    expect(errorsFor({ VITE_GOOGLE_MAPS_MAP_ID: mapId })).toContain('MAP_ID');
  });

  it('never prints a refused value', () => {
    const report = errorsFor({
      VITE_GOOGLE_MAPS_BROWSER_KEY: 'hidden-key-value',
      VITE_GOOGLE_MAPS_MAP_ID: 'hidden id value',
    });
    expect(report).not.toContain('hidden');
  });

  it.each([
    'VITE_GOOGLE_MAPS_SERVER_KEY',
    'VITE_RAZORPAY_KEY_ID',
    'VITE_API_KEY',
    'VITE_API_BASE_URL',
    'VITE_JWT',
    'VITE_PASSWD',
    'VITE_PASSWORD',
    'VITE_DEV_AUTH_TOKEN',
    'VITE_CLIENT_SECRET',
    'VITE_POSTGRES_URL',
    'VITE_ANYTHING_ELSE',
    'VITE_google_maps_map_id',
  ])('refuses the unapproved variable %s without printing it', (name) => {
    const report = errorsFor({ [name]: 'super-secret-value' });
    expect(report).toContain(`${name} is not an approved browser variable`);
    expect(report).not.toContain('super-secret-value');
  });

  it('ignores variables that cannot reach the bundle, and empty ones', () => {
    expect(validateBuildEnv({ ...good, RAZORPAY_KEY_SECRET: 's', VITE_UNUSED: '' }).errors).toEqual(
      [],
    );
  });

  it.each([' ', '  ', '\t', '\n', '\u00a0'])(
    'refuses whitespace %j around either value',
    (space) => {
      for (const name of ['VITE_GOOGLE_MAPS_BROWSER_KEY', 'VITE_GOOGLE_MAPS_MAP_ID'] as const) {
        for (const bad of [`${space}${good[name]}`, `${good[name]}${space}`, space]) {
          expect(errorsFor({ [name]: bad })).toContain(
            `${name} has leading or trailing whitespace`,
          );
        }
      }
    },
  );

  it('refuses the server key in any VITE_ variable', () => {
    expect(errorsFor({ GOOGLE_MAPS_SERVER_KEY: KEY })).toContain('server key');
    const hidden = errorsFor({
      GOOGLE_MAPS_SERVER_KEY: OTHER_KEY,
      VITE_ANALYTICS_ID: OTHER_KEY,
    });
    expect(hidden).toContain('VITE_ANALYTICS_ID holds the server key');
    expect(hidden).not.toContain(OTHER_KEY);
  });

  it('allows a Google key only in the browser key variable', () => {
    expect(errorsFor({ VITE_OTHER: OTHER_KEY })).toContain('VITE_OTHER holds a Google API key');
  });

  describe('CI build', () => {
    const ci = {
      MAPS_CI_BUILD: 'true',
      VITE_GOOGLE_MAPS_BROWSER_KEY: 'ci-build-only',
      VITE_GOOGLE_MAPS_MAP_ID: 'ci-build-only',
    };

    it('compiles with the CI placeholder and says it must not be deployed', () => {
      const report = validateBuildEnv(ci);
      expect(report.errors).toEqual([]);
      expect(report.warnings.join()).toContain('must not be deployed');
    });

    it.each([
      '',
      ' ci-build-only',
      'ci-build-only ',
      'CI-BUILD-ONLY',
      'ci-build-only-2',
      'DEMO_MAP_ID',
      KEY,
      '4f2a9c1b7d3e8a06',
    ])('accepts only the exact placeholder, not %j', (other) => {
      for (const name of ['VITE_GOOGLE_MAPS_BROWSER_KEY', 'VITE_GOOGLE_MAPS_MAP_ID']) {
        expect(validateBuildEnv({ ...ci, [name]: other }).errors.join()).toContain(
          `${name} must be exactly`,
        );
      }
    });

    it('still refuses unapproved variables', () => {
      expect(validateBuildEnv({ ...ci, VITE_DEV_AUTH_TOKEN: 't' }).errors).toHaveLength(1);
    });

    it.each(['1', 'false', 'TRUE', ' true ', 'true\n'])('rejects the flag value %j', (flag) => {
      expect(validateBuildEnv({ ...ci, MAPS_CI_BUILD: flag }).errors.join()).toContain(
        'MAPS_CI_BUILD must be unset or exactly',
      );
      expect(validateBuildEnv({ ...good, MAPS_CI_BUILD: flag }).errors).toHaveLength(1);
    });

    it('is never applied without the flag', () => {
      expect(validateBuildEnv({ ...ci, MAPS_CI_BUILD: '' }).errors).toHaveLength(2);
    });
  });
});
