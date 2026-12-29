import { render } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { MapShell } from './MapShell';

const seen = vi.hoisted(() => [] as { onError: unknown; libraries: unknown }[]);
vi.mock('@vis.gl/react-google-maps', () => ({
  APIProvider: (props: { onError: unknown; libraries: unknown }) => {
    seen.push(props);
    return null;
  },
}));

beforeEach(() => {
  seen.length = 0;
  vi.stubEnv('VITE_GOOGLE_MAPS_BROWSER_KEY', 'test-key');
});
afterEach(() => vi.unstubAllEnvs());

describe('MapShell', () => {
  it('keeps the props that restart Google loading identical across renders', () => {
    // A new callback from the host on every render, which must not reach APIProvider.
    const shell = (label: string) => (
      <MapShell locale="en-IN" onError={() => label} map={<span />}>
        {label}
      </MapShell>
    );
    const { rerender } = render(shell('one'));
    rerender(shell('two'));
    rerender(shell('three'));
    expect(seen.length).toBeGreaterThan(2);
    expect(new Set(seen.map((p) => p.onError)).size).toBe(1);
    expect(new Set(seen.map((p) => p.libraries)).size).toBe(1);
  });
});
