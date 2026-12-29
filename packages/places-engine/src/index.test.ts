import { describe, expect, it, vi } from 'vitest';
import { createPlacesService } from './index';

const ll = (lat: number, lng: number) => ({ lat: () => lat, lng: () => lng });

function fakeLib(overrides: Record<string, unknown> = {}) {
  class Token {}
  class Place {
    static searchNearby = vi.fn(() =>
      Promise.resolve({
        places: [
          {
            id: 'n1',
            displayName: 'Clinic',
            formattedAddress: '1 Main Rd',
            location: ll(19.1, 72.9),
          },
          { id: 'bad', location: null },
        ],
      }),
    );
    id: string;
    displayName = 'Andheri East';
    formattedAddress = 'Andheri East, Mumbai';
    location = ll(19.11, 72.87);
    constructor(opts: { id: string }) {
      this.id = opts.id;
    }
    fetchFields = vi.fn(() => Promise.resolve());
  }
  const AutocompleteSuggestion = {
    fetchAutocompleteSuggestions: vi.fn(() =>
      Promise.resolve({
        suggestions: [
          {
            placePrediction: {
              placeId: 'p1',
              text: { text: 'Andheri East, Mumbai' },
              mainText: { text: 'Andheri East' },
              secondaryText: { text: 'Mumbai' },
            },
          },
          { queryPrediction: {} },
        ],
      }),
    ),
  };
  return {
    AutocompleteSessionToken: Token,
    Place,
    AutocompleteSuggestion,
    ...overrides,
  } as unknown as google.maps.PlacesLibrary;
}

describe('places-engine', () => {
  it('maps autocomplete suggestions, skipping non-place predictions, and passes a session token', async () => {
    const lib = fakeLib();
    const svc = createPlacesService(lib, { region: 'in' });
    const out = await svc.suggest('Andheri', { lat: 19, lng: 72 });
    expect(out).toEqual([
      {
        placeId: 'p1',
        primaryText: 'Andheri East',
        secondaryText: 'Mumbai',
        fullText: 'Andheri East, Mumbai',
      },
    ]);
    const req = (
      lib.AutocompleteSuggestion.fetchAutocompleteSuggestions as unknown as ReturnType<typeof vi.fn>
    ).mock.calls[0]?.[0] as Record<string, unknown>;
    expect(req.sessionToken).toBeDefined();
    expect(req.includedRegionCodes).toEqual(['in']);
    expect(await svc.suggest('   ')).toEqual([]);
  });

  it('resolves a suggestion using only the requested fields', async () => {
    const svc = createPlacesService(fakeLib());
    const place = await svc.resolve({
      placeId: 'p1',
      primaryText: 'A',
      secondaryText: '',
      fullText: 'A',
    });
    expect(place).toMatchObject({
      id: 'p1',
      address: 'Andheri East, Mumbai',
      location: { lat: 19.11, lng: 72.87 },
      source: 'search',
    });
  });

  it('wraps API failures as places errors', async () => {
    const lib = fakeLib({
      AutocompleteSuggestion: {
        fetchAutocompleteSuggestions: vi.fn(() =>
          Promise.reject(new Error('Places API (New) has not been used')),
        ),
      },
    });
    await expect(createPlacesService(lib).suggest('abc')).rejects.toMatchObject({ code: 'places' });
  });

  it('nearby search validates input, uses a field mask and drops places without coordinates', async () => {
    const lib = fakeLib();
    const svc = createPlacesService(lib);
    await expect(svc.nearby({ lat: 500, lng: 0 }, 1000, ['hospital'])).rejects.toMatchObject({
      code: 'invalid-coordinates',
    });
    const found = await svc.nearby({ lat: 19, lng: 72 }, 1000, ['hospital']);
    expect(found).toHaveLength(1);
    expect(found[0]).toMatchObject({ name: 'Clinic', address: '1 Main Rd' });
    const call = (lib.Place.searchNearby as unknown as ReturnType<typeof vi.fn>).mock
      .calls[0]?.[0] as { fields: string[] };
    expect(call.fields).toEqual(['id', 'displayName', 'formattedAddress', 'location']);
  });
});
