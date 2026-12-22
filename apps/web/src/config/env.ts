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

const PLACEHOLDER = /^(your[-_ ]|change[-_ ]?me|xxx|<)/i;

/** Validates the Vite environment once at startup. Never logs or returns secrets in messages. */
export function validateEnv(raw: RawEnv, opts: { production?: boolean } = {}): EnvReport {
  const errors: string[] = [];
  const warnings: string[] = [];
  const env: AppEnv = { googleMapsKey: '' };

  const key = raw.VITE_GOOGLE_MAPS_BROWSER_KEY?.trim() ?? '';
  if (!key) errors.push('VITE_GOOGLE_MAPS_BROWSER_KEY is not set.');
  else if (PLACEHOLDER.test(key))
    errors.push('VITE_GOOGLE_MAPS_BROWSER_KEY still holds the example placeholder.');
  else {
    env.googleMapsKey = key;
    if (!key.startsWith('AIza'))
      warnings.push('The Google Maps key does not look like a browser API key.');
  }

  const mapId = raw.VITE_GOOGLE_MAPS_MAP_ID?.trim();
  if (mapId) env.mapId = mapId;
  else
    warnings.push(
      'VITE_GOOGLE_MAPS_MAP_ID is not set; using the development map ID (no custom style).',
    );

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
