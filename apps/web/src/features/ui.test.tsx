import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it, vi } from 'vitest';
import { ApiError } from '@takemyhelp/api-client';
import type { ExpertViewModel } from '@takemyhelp/map-types';
import TakemyhelpMaps from '../federation/TakemyhelpMaps';
import { NearbyWorkersPanel } from './nearby/NearbyWorkersPanel';
import { SearchBar } from './search/SearchBar';
import type { PlacesService } from '../services/places';

const base = {
  configured: true,
  hasLocation: true,
  loading: false,
  error: null,
  experts: [] as ExpertViewModel[],
  radiusKm: 3,
  minRadiusKm: 3,
  maxRadiusKm: 5,
  onRadiusChange: vi.fn(),
  onRetry: vi.fn(),
};
const expert: ExpertViewModel = {
  id: '1',
  name: 'Asha Patil',
  subtitle: 'Plumber',
  distanceKm: 1.2,
  availability: 'available',
  availabilityLabel: 'Available',
  raw: {},
};

describe('NearbyWorkersPanel', () => {
  it('renders helpers with distance and availability', () => {
    render(<NearbyWorkersPanel {...base} experts={[expert]} />);
    expect(screen.getByText('1 helper nearby')).toBeInTheDocument();
    expect(screen.getByText('Asha Patil')).toBeInTheDocument();
    expect(screen.getByText('1.2 km away')).toBeInTheDocument();
    expect(screen.getByText('Available')).toBeInTheDocument();
  });

  it('shows an empty state and offers the 5 km expansion', async () => {
    const onRadiusChange = vi.fn();
    render(<NearbyWorkersPanel {...base} onRadiusChange={onRadiusChange} />);
    expect(screen.getByText('No helpers within 3 km')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Search within 5 km' }));
    expect(onRadiusChange).toHaveBeenCalledWith(5);
  });

  it('shows auth and generic error states with retry', async () => {
    const onRetry = vi.fn();
    const { rerender } = render(
      <NearbyWorkersPanel {...base} error={new ApiError('auth', 'x', 401)} onRetry={onRetry} />,
    );
    expect(screen.getByText('Sign in to see nearby helpers')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Try again' }));
    expect(onRetry).toHaveBeenCalled();
    rerender(<NearbyWorkersPanel {...base} error={new ApiError('network', 'x')} />);
    expect(screen.getByText("Can't reach TakeMyHelp")).toBeInTheDocument();
  });

  it('shows loading skeletons and the unconfigured state', () => {
    const { rerender } = render(<NearbyWorkersPanel {...base} loading />);
    expect(screen.getByLabelText('Loading helpers')).toBeInTheDocument();
    rerender(<NearbyWorkersPanel {...base} configured={false} />);
    expect(screen.getByText('Nearby helpers unavailable')).toBeInTheDocument();
  });

  it('prompts for a location when none is chosen', () => {
    render(<NearbyWorkersPanel {...base} hasLocation={false} />);
    expect(screen.getByText('Choose where you need help')).toBeInTheDocument();
  });
});

describe('SearchBar', () => {
  it('shows suggestions, resolves a pick and reports it', async () => {
    const place = {
      id: 'p1',
      address: 'Andheri East, Mumbai',
      location: { lat: 19.11, lng: 72.87 },
      source: 'search' as const,
    };
    const places: PlacesService = {
      suggest: vi.fn(() =>
        Promise.resolve([
          {
            placeId: 'p1',
            primaryText: 'Andheri East',
            secondaryText: 'Mumbai',
            fullText: 'Andheri East, Mumbai',
          },
        ]),
      ),
      resolve: vi.fn(() => Promise.resolve(place)),
    };
    const onSelect = vi.fn();
    render(<SearchBar places={places} recent={[]} ariaLabel="Search" onSelect={onSelect} />);
    await userEvent.type(screen.getByRole('combobox', { name: 'Search' }), 'Andheri');
    const option = await screen.findByRole('option', { name: /Andheri East/ });
    await userEvent.click(option);
    await waitFor(() => expect(onSelect).toHaveBeenCalledWith(place));
  });

  it('lists recent searches and surfaces place errors', async () => {
    const recent = [
      { address: 'Powai, Mumbai', location: { lat: 1, lng: 1 }, source: 'search' as const },
    ];
    const places: PlacesService = {
      suggest: vi.fn(() => Promise.reject(new Error('Places API (New) is not enabled'))),
      resolve: vi.fn(),
    };
    render(<SearchBar places={places} recent={recent} ariaLabel="Search" onSelect={vi.fn()} />);
    await userEvent.click(screen.getByRole('combobox'));
    expect(await screen.findByText('Powai, Mumbai')).toBeInTheDocument();
    await userEvent.type(screen.getByRole('combobox'), 'Mumbai');
    expect(await screen.findByText('Places API (New) is not enabled')).toBeInTheDocument();
  });
});

describe('TakemyhelpMaps', () => {
  it('shows a clear error when the API key is missing', () => {
    render(<TakemyhelpMaps googleMapsApiKey="" />);
    expect(screen.getByRole('alert')).toHaveTextContent('Google Maps API key is missing');
  });
});
