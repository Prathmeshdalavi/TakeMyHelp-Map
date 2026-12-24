import { APIProvider } from '@vis.gl/react-google-maps';
import {
  useCallback,
  useEffect,
  useRef,
  useState,
  useSyncExternalStore,
  type ReactNode,
} from 'react';
import { ErrorState, LoadingOverlay, MapsErrorBoundary } from '../components/ui';
import type { MapsApiError } from './contract';

const LIBRARIES = ['marker'];
const REJECTED = 'Google rejected the map key.';

type GoogleWindow = Window & {
  gm_authFailure?: (() => void) & { tmh?: true };
  tmhMapsKeyRejected?: boolean;
};
const rejectionListeners = new Set<() => void>();

/**
 * Google calls `gm_authFailure` once per page when the key is invalid, restricted or billing is off.
 * Every map opened afterwards uses a half-working API that throws, so the answer is kept for the page.
 */
function watchKey() {
  const w = window as GoogleWindow;
  if (w.gm_authFailure?.tmh) return;
  const previous = w.gm_authFailure;
  w.gm_authFailure = Object.assign(
    () => {
      w.tmhMapsKeyRejected = true;
      rejectionListeners.forEach((listener) => listener());
      previous?.();
    },
    { tmh: true as const },
  );
}

const subscribeToRejection = (listener: () => void) => {
  watchKey();
  rejectionListeners.add(listener);
  return () => void rejectionListeners.delete(listener);
};
const keyRejected = () => Boolean((window as GoogleWindow).tmhMapsKeyRejected);
export const useKeyRejected = () => useSyncExternalStore(subscribeToRejection, keyRejected);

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

  // A refused key cannot be recovered from in this page, so it is not offered a retry.
  const rejected = useKeyRejected();
  useEffect(() => {
    if (rejected) report.current?.({ status: 0, code: 'MAP_LOAD_FAILED', message: REJECTED });
  }, [rejected]);

  // APIProvider runs its loading effect again whenever `onError` or `libraries` is a new object, and
  // each run during a load adds another failure report. Both must keep their identity between renders.
  const scriptFailed = useCallback(() => fail('The Google Maps script failed to load.'), [fail]);

  const scriptLoaded = useCallback(() => setLoaded(true), []);

  const [language = 'en', region] = locale.split('-');

  return (
    <div className="tmh-root tmh-host">
      {children}
      <div className="tmh-host__map">
        <MapsErrorBoundary>
          {!key ? (
            <ErrorState
              title="The map is not configured"
              message="You can still enter coordinates."
            />
          ) : rejected ? (
            <ErrorState
              title="The map could not load"
              message={`${REJECTED} Reload the page once the key is fixed.`}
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
        </MapsErrorBoundary>
      </div>
    </div>
  );
}
