// @vitest-environment node
import type { ConfigEnv, UserConfig } from 'vite';
import { afterEach, describe, expect, it, vi } from 'vitest';
import config from '../vite.config';

const resolve = config as (env: ConfigEnv) => UserConfig;
const MODES = ['production', 'staging', 'development', 'test', 'preview', 'anything'];
const settings = (key: string, mapId: string) => {
  vi.stubEnv('VITE_GOOGLE_MAPS_BROWSER_KEY', key);
  vi.stubEnv('VITE_GOOGLE_MAPS_MAP_ID', mapId);
  vi.stubEnv('MAPS_CI_BUILD', '');
};

afterEach(() => {
  vi.unstubAllEnvs();
  vi.restoreAllMocks();
});

describe('build modes', () => {
  it.each(MODES)('refuses a %s build without settings', (mode) => {
    settings('', '');
    expect(() => resolve({ command: 'build', mode })).toThrow('Build refused');
  });

  it.each(MODES)('refuses a %s build with an unapproved variable', (mode) => {
    settings(`AIza${'Ab1_-'.repeat(7)}`, '4f2a9c1b7d3e8a06');
    vi.stubEnv('VITE_RAZORPAY_KEY_ID', 'x');
    expect(() => resolve({ command: 'build', mode })).toThrow('VITE_RAZORPAY_KEY_ID');
  });

  it.each(MODES)('allows a %s build with well-formed settings', (mode) => {
    settings(`AIza${'Ab1_-'.repeat(7)}`, '4f2a9c1b7d3e8a06');
    expect(() => resolve({ command: 'build', mode })).not.toThrow();
  });

  it.each(['', 'DEMO_MAP_ID', 'bad id'])(
    'refuses a production build whose Map ID is %j',
    (mapId) => {
      settings(`AIza${'Ab1_-'.repeat(7)}`, mapId);
      expect(() => resolve({ command: 'build', mode: 'production' })).toThrow(
        'VITE_GOOGLE_MAPS_MAP_ID',
      );
    },
  );

  it('does not require settings for the dev server', () => {
    settings('', '');
    expect(() => resolve({ command: 'serve', mode: 'development' })).not.toThrow();
  });

  it('keeps the default VITE_ prefix, which the allowlist relies on', () => {
    settings('', '');
    const resolved = resolve({ command: 'serve', mode: 'development' });
    expect(resolved.envPrefix).toBeUndefined();
    expect(resolved.define).toBeUndefined();
  });
});
