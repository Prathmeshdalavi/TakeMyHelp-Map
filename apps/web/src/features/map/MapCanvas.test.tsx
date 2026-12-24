import { render, screen } from '@testing-library/react';
import type { ReactNode } from 'react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { MapCanvas } from './MapCanvas';

const map = vi.hoisted(() => ({ props: {} as Record<string, unknown> }));

vi.mock('@vis.gl/react-google-maps', () => ({
  Map: ({ children, ...props }: { children?: ReactNode }) => {
    map.props = props;
    return <div>{children}</div>;
  },
}));

const draw = (mapId?: string) =>
  render(
    <MapCanvas mapId={mapId}>
      <span>pin</span>
    </MapCanvas>,
  );

let warn: ReturnType<typeof vi.spyOn>;
beforeEach(() => {
  warn = vi.spyOn(console, 'warn').mockImplementation(() => {});
});
afterEach(() => vi.restoreAllMocks());

describe('MapCanvas Map ID', () => {
  it('passes a real Map ID to the map without a warning', () => {
    draw('4f2a9c1b7d3e8a06');
    expect(map.props.mapId).toBe('4f2a9c1b7d3e8a06');
    expect(screen.queryByRole('note')).not.toBeInTheDocument();
    expect(warn).not.toHaveBeenCalled();
  });

  it.each([undefined, '', '   '])('warns and substitutes nothing when it is %j', (mapId) => {
    draw(mapId);
    expect(map.props).not.toHaveProperty('mapId');
    expect(screen.getByRole('note')).toHaveTextContent('VITE_GOOGLE_MAPS_MAP_ID is not set');
    expect(warn).toHaveBeenCalledWith(expect.stringContaining('VITE_GOOGLE_MAPS_MAP_ID'));
    expect(screen.getByText('pin')).toBeInTheDocument();
  });

  it('uses the demo ID only when it is configured explicitly', () => {
    draw('DEMO_MAP_ID');
    expect(map.props.mapId).toBe('DEMO_MAP_ID');
    expect(screen.queryByRole('note')).not.toBeInTheDocument();
  });
});
