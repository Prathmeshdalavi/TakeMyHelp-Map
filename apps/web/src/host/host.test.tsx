import { act, render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { useState, type ReactNode } from 'react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { LatLng, MapsHostApi, MapsHostContext, ZoneShape } from './contract';
import { parseCoordinates, parsePolygon, toServiceZone } from './geo';
import LocationPicker from './LocationPicker';
import manifest, { contractVersion } from './manifest';
import ZoneMap from './ZoneMap';

/** Stand-in for Google Maps: records listeners, shapes and provider settings. */
const maps = vi.hoisted(() => ({
  listeners: {} as Record<string, (e?: unknown) => void>,
  provider: {} as { apiKey?: string; libraries?: string[]; language?: string; region?: string },
  shapes: [] as Array<{ options: Record<string, unknown>; click?: () => void; removed: boolean }>,
  fitBounds: vi.fn(),
  panTo: vi.fn(),
  setZoom: vi.fn(),
  zoom: 4,
  fakeMap: null as unknown,
}));

vi.mock('@vis.gl/react-google-maps', () => {
  maps.fakeMap = {
    addListener: (name: string, fn: (e?: unknown) => void) => {
      maps.listeners[name] = fn;
      return { remove: () => delete maps.listeners[name] };
    },
    fitBounds: maps.fitBounds,
    panTo: maps.panTo,
    getZoom: () => maps.zoom,
    setZoom: (zoom: number) => {
      maps.zoom = zoom;
      maps.setZoom(zoom);
    },
  };
  return {
    APIProvider: (props: { children: ReactNode } & typeof maps.provider) => {
      Object.assign(maps.provider, props);
      return <>{props.children}</>;
    },
    Map: ({ children }: { children?: ReactNode }) => <div>{children}</div>,
    AdvancedMarker: ({
      title,
      onDragEnd,
      draggable,
    }: {
      title?: string;
      draggable?: boolean;
      onDragEnd?: (e: unknown) => void;
    }) => (
      <button
        type="button"
        data-draggable={String(Boolean(draggable))}
        onClick={() => onDragEnd?.({ latLng: { lat: () => 18.5, lng: () => 73.8 } })}
      >
        {title}
      </button>
    ),
    useMap: () => maps.fakeMap,
  };
});

class Shape {
  record: (typeof maps.shapes)[number];
  constructor(options: Record<string, unknown>) {
    this.record = { options, removed: false };
    maps.shapes.push(this.record);
  }
  addListener(_: string, fn: () => void) {
    this.record.click = fn;
  }
  setMap(map: unknown) {
    if (map === null) this.record.removed = true;
  }
}

const context: MapsHostContext = {
  contractVersion: 1,
  role: 'ADMIN',
  permissions: [],
  locale: 'en-IN',
};
const hostReturning = (get: (path: string) => Promise<unknown>) =>
  ({ get: vi.fn(get) }) as unknown as MapsHostApi & { get: ReturnType<typeof vi.fn> };
const served = () => hostReturning(async () => ({ serviceable: true, zone: { city: 'Mumbai' } }));

function Controlled({
  host = served(),
  disabled,
  initial = null,
  onChange,
}: {
  host?: MapsHostApi;
  disabled?: boolean;
  initial?: LatLng | null;
  onChange?: (v: LatLng | null) => void;
}) {
  const [value, setValue] = useState<LatLng | null>(initial);
  return (
    <LocationPicker
      host={host}
      context={context}
      value={value}
      disabled={disabled}
      onChange={(v) => {
        setValue(v);
        onChange?.(v);
      }}
    />
  );
}

beforeEach(() => {
  vi.stubEnv('VITE_GOOGLE_MAPS_BROWSER_KEY', 'test-key');
  maps.shapes.length = 0;
  maps.listeners = {};
  maps.zoom = 4;
  maps.setZoom.mockClear();
  vi.stubGlobal('google', {
    maps: {
      Circle: Shape,
      Polygon: Shape,
      LatLngBounds: class {
        extend() {}
      },
    },
  });
});
afterEach(() => {
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
  vi.clearAllMocks();
});

describe('manifest', () => {
  it('reports contract version 1 as default and named export, as the host loader reads it', () => {
    expect(manifest.contractVersion).toBe(1);
    expect(contractVersion).toBe(1);
  });
});

describe('coordinate and boundary parsing', () => {
  it('accepts latitude-first pairs and rejects anything else', () => {
    expect(parseCoordinates(' 19.076, 72.877 ')).toEqual({ lat: 19.076, lng: 72.877 });
    expect(parseCoordinates('-33.9 151.2')).toEqual({ lat: -33.9, lng: 151.2 });
    expect(parseCoordinates('200, 10')).toBeNull();
    expect(parseCoordinates('Andheri West')).toBeNull();
    expect(parseCoordinates('19.076')).toBeNull();
  });

  it('reads longitude-first GeoJSON with holes, and falls back to the circle when malformed', () => {
    const ring = [
      [72, 19],
      [73, 19],
      [73, 20],
      [72, 19],
    ];
    const polygon = JSON.stringify({ type: 'Polygon', coordinates: [ring, ring] });
    expect(parsePolygon(polygon)?.[0]?.[0]).toEqual({ lat: 19, lng: 72 });
    expect(parsePolygon(polygon)).toHaveLength(2);
    expect(parsePolygon('{not json')).toBeNull();
    expect(parsePolygon(JSON.stringify({ type: 'Point', coordinates: [1, 2] }))).toBeNull();
    const zone: ZoneShape = {
      id: 'z',
      name: 'Z',
      latitude: 19,
      longitude: 72,
      radiusKm: 4,
      active: true,
      boundaryGeoJson: 'broken',
    };
    expect(toServiceZone(zone)).toMatchObject({ kind: 'circle', radiusKm: 4, muted: false });
    expect(toServiceZone({ ...zone, boundaryGeoJson: polygon, active: false })).toMatchObject({
      kind: 'polygon',
      muted: true,
    });
  });
});

describe('LocationPicker', () => {
  it('loads only the marker library with its own key and the host locale', () => {
    render(<Controlled />);
    expect(maps.provider).toMatchObject({ apiKey: 'test-key', language: 'en', region: 'IN' });
    expect(maps.provider.libraries).toEqual(['marker']);
  });

  it('reports a map click, a marker drag and typed coordinates in contract shape', async () => {
    const onChange = vi.fn();
    render(<Controlled onChange={onChange} />);
    act(() => maps.listeners['click']?.({ latLng: { lat: () => 19.1, lng: () => 72.9 } }));
    expect(onChange).toHaveBeenLastCalledWith({ latitude: 19.1, longitude: 72.9 });

    await userEvent.click(screen.getByRole('button', { name: 'Selected location' }));
    expect(onChange).toHaveBeenLastCalledWith({ latitude: 18.5, longitude: 73.8 });

    await userEvent.type(screen.getByLabelText('Search by coordinates'), '19.2, 72.8{Enter}');
    expect(onChange).toHaveBeenLastCalledWith({ latitude: 19.2, longitude: 72.8 });
    expect(maps.panTo).toHaveBeenLastCalledWith({ lat: 19.2, lng: 72.8 });
  });

  const typeCoordinates = async (text: string) => {
    const box = screen.getByLabelText('Search by coordinates');
    await userEvent.clear(box);
    await userEvent.type(box, `${text}{Enter}`);
  };

  it('brings a typed point to street level', async () => {
    render(<Controlled />);
    await typeCoordinates('19.2, 72.8');
    expect(maps.setZoom).toHaveBeenCalledExactlyOnceWith(15);
  });

  it('brings a point the host sets later to street level', () => {
    const view = render(
      <LocationPicker host={served()} context={context} value={null} onChange={vi.fn()} />,
    );
    view.rerender(
      <LocationPicker
        host={served()}
        context={context}
        value={{ latitude: 19.2, longitude: 72.8 }}
        onChange={vi.fn()}
      />,
    );
    expect(maps.setZoom).toHaveBeenCalledExactlyOnceWith(15);
  });

  it('keeps the zoom the user chose', async () => {
    render(<Controlled />);
    maps.zoom = 7;
    await typeCoordinates('19.2, 72.8');
    expect(maps.panTo).toHaveBeenLastCalledWith({ lat: 19.2, lng: 72.8 });
    expect(maps.setZoom).not.toHaveBeenCalled();
  });

  it('does not zoom for a point picked on the map', () => {
    render(<Controlled />);
    act(() => maps.listeners.click?.({ latLng: { lat: () => 19.1, lng: () => 72.9 } }));
    expect(maps.panTo).toHaveBeenLastCalledWith({ lat: 19.1, lng: 72.9 });
    expect(maps.setZoom).not.toHaveBeenCalled();
  });

  it('explains bad input and does not change the value', async () => {
    const onChange = vi.fn();
    render(<Controlled onChange={onChange} />);
    await userEvent.type(screen.getByLabelText('Search by coordinates'), 'Andheri{Enter}');
    expect(screen.getByRole('alert')).toHaveTextContent('Enter latitude and longitude');
    expect(onChange).not.toHaveBeenCalled();
  });

  it('shows the selected coordinates and the zone from the host API', async () => {
    const host = served();
    render(<Controlled host={host} initial={{ latitude: 19.076, longitude: 72.877 }} />);
    await screen.findByText(/Serviceable · Mumbai/);
    expect(screen.getByText('19.07600, 72.87700')).toBeInTheDocument();
    expect(host.get).toHaveBeenCalledWith('/admin/zones/lookup', {
      latitude: 19.076,
      longitude: 72.877,
    });
  });

  it('falls back to /zones/check, and reports the error when both are refused', async () => {
    const fallback = hostReturning(async (path) => {
      if (path === '/admin/zones/lookup') throw { status: 403, code: 'FORBIDDEN', message: 'no' };
      return { serviceable: false };
    });
    const { unmount } = render(
      <Controlled host={fallback} initial={{ latitude: 1, longitude: 2 }} />,
    );
    await screen.findByText(/Outside the service area/);
    unmount();

    const onError = vi.fn();
    const down = hostReturning(async () => {
      throw { status: 500, code: 'SERVER', message: 'down' };
    });
    render(
      <LocationPicker
        host={down}
        context={context}
        value={{ latitude: 1, longitude: 2 }}
        onChange={vi.fn()}
        onError={onError}
      />,
    );
    await screen.findByText(/could not be checked/);
    expect(onError).toHaveBeenCalledWith({ status: 500, code: 'SERVER', message: 'down' });
  });

  it('uses the device position, and reports a refusal', async () => {
    const onChange = vi.fn();
    const getCurrentPosition = vi.fn((ok: PositionCallback) =>
      ok({ coords: { latitude: 19, longitude: 72, accuracy: 5 }, timestamp: 0 } as never),
    );
    vi.stubGlobal('navigator', { ...navigator, geolocation: { getCurrentPosition } });
    render(<Controlled onChange={onChange} />);
    await userEvent.click(screen.getByRole('button', { name: 'Use my location' }));
    await waitFor(() => expect(onChange).toHaveBeenCalledWith({ latitude: 19, longitude: 72 }));

    getCurrentPosition.mockImplementation(((_: unknown, fail: PositionErrorCallback) =>
      fail({ code: 1, PERMISSION_DENIED: 1, TIMEOUT: 3 } as GeolocationPositionError)) as never);
    await userEvent.click(screen.getByRole('button', { name: 'Use my location' }));
    expect(await screen.findByRole('alert')).toBeInTheDocument();
    expect(onChange).toHaveBeenCalledTimes(1);
  });

  it('changes nothing when disabled', () => {
    const onChange = vi.fn();
    render(<Controlled disabled initial={{ latitude: 1, longitude: 2 }} onChange={onChange} />);
    expect(screen.getByLabelText('Search by coordinates')).toBeDisabled();
    expect(screen.getByRole('button', { name: 'Use my location' })).toBeDisabled();
    expect(maps.listeners['click']).toBeUndefined();
    expect(screen.getByRole('button', { name: 'Selected location' })).toHaveAttribute(
      'data-draggable',
      'false',
    );
  });

  it('stays usable without a key and tells the host', async () => {
    vi.stubEnv('VITE_GOOGLE_MAPS_BROWSER_KEY', '');
    const onError = vi.fn();
    const onChange = vi.fn();
    render(
      <LocationPicker
        host={served()}
        context={context}
        value={null}
        onChange={onChange}
        onError={onError}
      />,
    );
    expect(screen.getByText('The map is not configured')).toBeInTheDocument();
    expect(onError).toHaveBeenCalledWith(expect.objectContaining({ code: 'MAP_NOT_CONFIGURED' }));
    await userEvent.type(screen.getByLabelText('Search by coordinates'), '1, 2{Enter}');
    expect(onChange).toHaveBeenCalledWith({ latitude: 1, longitude: 2 });
  });

  it('reports a rejected key', () => {
    const onError = vi.fn();
    render(
      <LocationPicker
        host={served()}
        context={context}
        value={null}
        onChange={vi.fn()}
        onError={onError}
      />,
    );
    act(() => (window as unknown as { gm_authFailure: () => void }).gm_authFailure());
    expect(screen.getByText('The map could not load')).toBeInTheDocument();
    expect(onError).toHaveBeenCalledWith(expect.objectContaining({ code: 'MAP_LOAD_FAILED' }));
  });

  it('never touches browser storage or the network itself', async () => {
    const fetchSpy = vi.fn();
    vi.stubGlobal('fetch', fetchSpy);
    const read = vi.spyOn(Storage.prototype, 'getItem');
    const write = vi.spyOn(Storage.prototype, 'setItem');
    render(<Controlled initial={{ latitude: 1, longitude: 2 }} />);
    await screen.findByText(/Serviceable/);
    expect(fetchSpy).not.toHaveBeenCalled();
    expect(read).not.toHaveBeenCalled();
    expect(write).not.toHaveBeenCalled();
  });
});

describe('ZoneMap', () => {
  const zones: ZoneShape[] = [
    { id: 'a', name: 'North', latitude: 19, longitude: 72, radiusKm: 3, active: true },
    {
      id: 'b',
      name: 'South',
      latitude: 18,
      longitude: 73,
      radiusKm: 2,
      active: false,
      boundaryGeoJson: JSON.stringify({
        type: 'Polygon',
        coordinates: [
          [
            [73, 18],
            [73.1, 18],
            [73.1, 18.1],
            [73, 18],
          ],
        ],
      }),
    },
  ];
  const host = served();

  it('draws circles and boundaries, frames them and selects by shape, list and empty map', async () => {
    const onSelectZone = vi.fn();
    render(<ZoneMap host={host} context={context} zones={zones} onSelectZone={onSelectZone} />);
    expect(maps.shapes).toHaveLength(2);
    expect(maps.shapes[0]?.options['radius']).toBe(3000);
    expect(maps.shapes[1]?.options['paths']).toBeDefined();
    expect(maps.fitBounds).toHaveBeenCalledTimes(1);

    act(() => maps.shapes[1]?.click?.());
    expect(onSelectZone).toHaveBeenLastCalledWith('b');
    await userEvent.click(screen.getByRole('button', { name: /North/ }));
    expect(onSelectZone).toHaveBeenLastCalledWith('a');
    act(() => maps.listeners['click']?.());
    expect(onSelectZone).toHaveBeenLastCalledWith(null);
  });

  it('marks the selected zone, toggles it off and does not call the backend', async () => {
    const onSelectZone = vi.fn();
    render(
      <ZoneMap
        host={host}
        context={context}
        zones={zones}
        selectedZoneId="a"
        onSelectZone={onSelectZone}
      />,
    );
    const selected = screen.getByRole('button', { name: /North/ });
    expect(selected).toHaveAttribute('aria-pressed', 'true');
    await userEvent.click(selected);
    expect(onSelectZone).toHaveBeenCalledWith(null);
    expect(host.get).not.toHaveBeenCalled();
  });

  it('has an empty state', () => {
    render(<ZoneMap host={host} context={context} zones={[]} />);
    expect(screen.getByRole('status')).toHaveTextContent('No service zones');
    expect(maps.shapes).toHaveLength(0);
  });
});
