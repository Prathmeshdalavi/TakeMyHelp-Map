import { fireEvent, render, screen } from '@testing-library/react';
import type { ReactNode } from 'react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { LocationPickerProps } from './contract';
import LocationPicker from './LocationPicker';

const maps = vi.hoisted(() => ({
  click: undefined as ((e: unknown) => void) | undefined,
}));

vi.mock('@vis.gl/react-google-maps', () => {
  const map = {
    addListener: (name: string, fn: (e: unknown) => void) => {
      if (name === 'click') maps.click = fn;
      return { remove: () => {} };
    },
    panTo: () => {},
    getZoom: () => 15,
    setZoom: () => {},
  };
  return {
    APIProvider: ({ children }: { children: ReactNode }) => <>{children}</>,
    Map: ({ children }: { children?: ReactNode }) => <div>{children}</div>,
    AdvancedMarker: () => <div data-testid="marker" />,
    useMap: () => map,
  };
});

const value = { latitude: 19.033, longitude: 73.0297 };
const onChange = vi.fn();

const picker = (props: Partial<LocationPickerProps> = {}) => (
  <LocationPicker
    value={value}
    onChange={onChange}
    host={{ get: () => new Promise<never>(() => {}) } as unknown as LocationPickerProps['host']}
    context={{ locale: 'en-IN' } as LocationPickerProps['context']}
    {...props}
  />
);

const pinNote = () => screen.queryByText(/marker cannot be displayed/);

beforeEach(() => {
  vi.stubEnv('VITE_GOOGLE_MAPS_BROWSER_KEY', 'test-key');
  vi.spyOn(console, 'warn').mockImplementation(() => {});
});
afterEach(() => {
  vi.unstubAllEnvs();
  vi.restoreAllMocks();
  onChange.mockReset();
  maps.click = undefined;
});

describe('LocationPicker Map ID', () => {
  it.each(['4f2a9c1b7d3e8a06', 'DEMO_MAP_ID'])('draws the marker with %s', (mapId) => {
    vi.stubEnv('VITE_GOOGLE_MAPS_MAP_ID', mapId);
    render(picker());
    expect(screen.getByTestId('marker')).toBeInTheDocument();
    expect(pinNote()).not.toBeInTheDocument();
  });

  it.each([false, true])('creates no marker without a Map ID (disabled: %s)', (disabled) => {
    vi.stubEnv('VITE_GOOGLE_MAPS_MAP_ID', '  ');
    render(picker({ disabled }));
    expect(screen.queryByTestId('marker')).not.toBeInTheDocument();
    expect(pinNote()).toBeInTheDocument();
    expect(screen.getByText('19.03300, 73.02970')).toBeInTheDocument();
  });

  it('still selects points by click and by typing, without submitting the host form', () => {
    vi.stubEnv('VITE_GOOGLE_MAPS_MAP_ID', '');
    const submit = vi.fn();
    render(<form onSubmit={submit}>{picker()}</form>);
    maps.click?.({ latLng: { lat: () => 18.5, lng: () => 73.8 } });
    expect(onChange).toHaveBeenLastCalledWith({ latitude: 18.5, longitude: 73.8 });
    const input = screen.getByLabelText('Search by coordinates');
    fireEvent.change(input, { target: { value: '19.076, 72.8777' } });
    fireEvent.keyDown(input, { key: 'Enter' });
    expect(onChange).toHaveBeenLastCalledWith({ latitude: 19.076, longitude: 72.8777 });
    fireEvent.click(screen.getByRole('button', { name: 'Go' }));
    expect(submit).not.toHaveBeenCalled();
  });

  it('draws the marker again once a Map ID is available', () => {
    vi.stubEnv('VITE_GOOGLE_MAPS_MAP_ID', '');
    const view = render(picker());
    expect(screen.queryByTestId('marker')).not.toBeInTheDocument();
    vi.stubEnv('VITE_GOOGLE_MAPS_MAP_ID', '4f2a9c1b7d3e8a06');
    view.rerender(picker());
    expect(screen.getByTestId('marker')).toBeInTheDocument();
    expect(pinNote()).not.toBeInTheDocument();
  });
});
