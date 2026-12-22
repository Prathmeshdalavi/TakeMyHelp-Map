import { APIProvider } from '@vis.gl/react-google-maps';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { useEffect, useMemo, useState } from 'react';
import '../styles/maps.css';
import { ErrorState, MapsErrorBoundary } from '../components/ui';
import { MapsExperience } from '../features/MapsExperience';
import type { TakemyhelpMapsProps } from '../types';

/**
 * Full-screen experience. NOT exposed to the main app and not part of the remote build: it calls
 * Google web services and the backend from the browser, which the host contract does not allow.
 * Kept for tests and as a source of reusable map features.
 */
export default function TakemyhelpMaps(props: TakemyhelpMapsProps) {
  const queryClient = useMemo(
    () => new QueryClient({ defaultOptions: { queries: { refetchOnWindowFocus: false } } }),
    [],
  );
  const [loadError, setLoadError] = useState<string | null>(null);
  const [attempt, setAttempt] = useState(0);

  // Google calls this global when the key is invalid, restricted or billing is off.
  useEffect(() => {
    const w = window as unknown as { gm_authFailure?: () => void };
    const previous = w.gm_authFailure;
    w.gm_authFailure = () => {
      setLoadError(
        'Google rejected the Maps API key. Check key restrictions, enabled APIs and billing.',
      );
      previous?.();
    };
    return () => {
      if (previous) w.gm_authFailure = previous;
      else delete w.gm_authFailure;
    };
  }, []);

  const key = props.googleMapsApiKey.trim();

  return (
    <div className={['tmh-root', props.className].filter(Boolean).join(' ')}>
      <MapsErrorBoundary>
        {!key ? (
          <ErrorState
            title="Google Maps API key is missing"
            message="Set VITE_GOOGLE_MAPS_BROWSER_KEY (or pass googleMapsApiKey) to load the map."
          />
        ) : loadError ? (
          <ErrorState
            title="The map could not load"
            message={loadError}
            onRetry={() => {
              setLoadError(null);
              setAttempt((n) => n + 1);
            }}
          />
        ) : (
          <APIProvider
            key={attempt}
            apiKey={key}
            libraries={['places', 'geocoding', 'marker']}
            {...(props.language ? { language: props.language } : {})}
            {...(props.region ? { region: props.region } : {})}
            onError={() =>
              setLoadError(
                'The Google Maps script failed to load. Check your connection and try again.',
              )
            }
          >
            <QueryClientProvider client={queryClient}>
              <MapsExperience {...props} />
            </QueryClientProvider>
          </APIProvider>
        )}
      </MapsErrorBoundary>
    </div>
  );
}
