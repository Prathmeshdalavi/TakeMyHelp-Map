import { browserKeyProblem, describeProblem, mapIdProblem } from './rules';
export interface AppEnv {
  googleMapsKey: string;
  mapId?: string;
  apiBaseUrl?: string;
  devAuthToken?: string;
}

export interface EnvReport {
  env: AppEnv;
  /** Problems that stop a feature from working. */
  errors: string[];
  /** Things to review but not blocking. */
  warnings: string[];
}

type RawEnv = Record<string, string | undefined>;

/**
 * Validates the Vite environment once at startup. Never logs or returns secrets in messages.
 * Development tolerates a missing Map ID and an unusual value with a warning; production does not.
 */
export function validateEnv(raw: RawEnv, opts: { production?: boolean } = {}): EnvReport {
  const errors: string[] = [];
  const warnings: string[] = [];
  const env: AppEnv = { googleMapsKey: '' };

  // Production judges the value exactly as given; development trims it and says so.
  const read = (name: string) => {
    const given = raw[name] ?? '';
    if (opts.production || given === given.trim()) return given;
    warnings.push(describeProblem(name, 'whitespace'));
    return given.trim();
  };

  const key = read('VITE_GOOGLE_MAPS_BROWSER_KEY');
  const keyProblem = browserKeyProblem(key);
  if (keyProblem) {
    const message = describeProblem('VITE_GOOGLE_MAPS_BROWSER_KEY', keyProblem);
    if (opts.production || keyProblem === 'missing' || keyProblem === 'placeholder') {
      errors.push(message);
    } else warnings.push(message);
  }
  if (!keyProblem || !errors.length) env.googleMapsKey = key;

  const mapId = read('VITE_GOOGLE_MAPS_MAP_ID');
  const idProblem = mapIdProblem(mapId);
  if (idProblem) {
    const message = describeProblem('VITE_GOOGLE_MAPS_MAP_ID', idProblem);
    if (opts.production) errors.push(message);
    else if (idProblem === 'missing') {
      warnings.push(
        `${message} No Map ID is used, so custom map style and markers are unavailable.`,
      );
    } else warnings.push(message);
  }
  if (mapId && !(idProblem && opts.production)) env.mapId = mapId;

  const base = raw.VITE_API_BASE_URL?.trim();
  if (base) {
    try {
      const url = new URL(base);
      if (url.protocol !== 'http:' && url.protocol !== 'https:') throw new Error('protocol');
      if (opts.production && url.protocol !== 'https:')
        warnings.push('VITE_API_BASE_URL should use https in production.');
      env.apiBaseUrl = base;
    } catch {
      errors.push('VITE_API_BASE_URL is not a valid http(s) URL.');
    }
  } else {
    warnings.push('VITE_API_BASE_URL is not set; nearby helpers are disabled.');
  }

  const token = raw.VITE_DEV_AUTH_TOKEN?.trim();
  if (token) {
    if (opts.production) errors.push('VITE_DEV_AUTH_TOKEN must not be set in a production build.');
    else env.devAuthToken = token;
  }

  return { env, errors, warnings };
}
