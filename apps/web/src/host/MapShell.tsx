import { APIProvider } from '@vis.gl/react-google-maps';
import { useCallback, useEffect, useRef, useState, type ReactNode } from 'react';
import { ErrorState, LoadingOverlay, MapsErrorBoundary } from '../components/ui';
import type { MapsApiError } from './contract';

const LIBRARIES = ['marker'];

/**
 * Common frame of the exposed components: loads Maps JavaScript with the module's own browser key
 * and shows an error state instead of a broken map. Only the `marker` library is requested; no
 * Places, Geocoding or Routes web service is called from the browser.
 */
export function MapShell({
  locale,
  onError,
  children,
  map,
}: {
  locale: string;
  onError?: ((error: MapsApiError) => void) | undefined;
  /** Content rendered outside the map area (search, lists, status). */
  children?: ReactNode;
  map: ReactNode;
}) {
  const key = (import.meta.env.VITE_GOOGLE_MAPS_BROWSER_KEY ?? '').trim();
  const [failure, setFailure] = useState<string | null>(null);
  const [attempt, setAttempt] = useState(0);
  const [loaded, setLoaded] = useState(false);
  const report = useRef(onError);
  report.current = onError;

  const fail = useCallback((message: string) => {
    setFailure(message);
    report.current?.({ status: 0, code: 'MAP_LOAD_FAILED', message });
  }, []);

  useEffect(() => {
    if (!key) {
      report.current?.({
        status: 0,
        code: 'MAP_NOT_CONFIGURED',
        message: 'The map has no browser key.',
      });
    }
  }, [key]);

  // Google calls this global when the key is invalid, restricted or billing is off.
  useEffect(() => {
    const w = window as unknown as { gm_authFailure?: () => void };
    const previous = w.gm_authFailure;
    const handler = () => {
      fail('Google rejected the map key.');
      previous?.();
    };
    w.gm_authFailure = handler;
    return () => {
      if (w.gm_authFailure !== handler) return;
      if (previous) w.gm_authFailure = previous;
      else delete w.gm_authFailure;
    };
  }, [fail]);

  // APIProvider runs its loading effect again whenever `onError` or `libraries` is a new object, and
  // each run during a load adds another failure report. Both must keep their identity between renders.
  const scriptFailed = useCallback(() => fail('The Google Maps script failed to load.'), [fail]);

  const scriptLoaded = useCallback(() => setLoaded(true), []);

  const [language = 'en', region] = locale.split('-');

  return (
    <div className="tmh-root tmh-host">
      <MapsErrorBoundary>
        {children}
        <div className="tmh-host__map">
          {!key ? (
            <ErrorState
              title="The map is not configured"
              message="You can still enter coordinates."
            />
          ) : failure ? (
            <ErrorState
              title="The map could not load"
              message={failure}
              onRetry={() => {
                setFailure(null);
                setAttempt((n) => n + 1);
              }}
            />
          ) : (
            <APIProvider
              key={attempt}
              apiKey={key}
              libraries={LIBRARIES}
              language={language}
              {...(region ? { region } : {})}
              onError={scriptFailed}
              onLoad={scriptLoaded}
            >
              {map}
              {!loaded && <LoadingOverlay />}
            </APIProvider>
          )}
        </div>
      </MapsErrorBoundary>
    </div>
  );
}
