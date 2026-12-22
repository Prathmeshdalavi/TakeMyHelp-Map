/**
 * Environment rules for a production build of the remote. Messages name variables, never values.
 */
export interface BuildEnvReport {
  errors: string[];
  warnings: string[];
}

const PLACEHOLDER = /^$|your[-_ ]|change[-_ ]?me|replace[-_ ]?me|^<.*>$|^x+$/i;
/** Names that must never be exposed to the browser through Vite's `VITE_` prefix. */
const SECRET_NAME = /^VITE_.*(SERVER|SECRET|TOKEN|PASSWORD|PRIVATE)/i;

export function validateBuildEnv(env: Record<string, string | undefined>): BuildEnvReport {
  const errors: string[] = [];
  const warnings: string[] = [];
  const value = (name: string) => (env[name] ?? '').trim();
  const key = value('VITE_GOOGLE_MAPS_BROWSER_KEY');
  const mapId = value('VITE_GOOGLE_MAPS_MAP_ID');

  if (PLACEHOLDER.test(key)) {
    errors.push('VITE_GOOGLE_MAPS_BROWSER_KEY is required (the Web Admin key).');
  } else if (!key.startsWith('AIza')) {
    warnings.push('VITE_GOOGLE_MAPS_BROWSER_KEY does not look like a Google API key.');
  }

  if (PLACEHOLDER.test(mapId)) {
    errors.push('VITE_GOOGLE_MAPS_MAP_ID is required.');
  } else if (mapId === 'DEMO_MAP_ID') {
    errors.push('VITE_GOOGLE_MAPS_MAP_ID must not be DEMO_MAP_ID, which is for testing only.');
  }

  for (const name of Object.keys(env)) {
    if (SECRET_NAME.test(name) && value(name)) {
      errors.push(`${name} must not be set: VITE_ variables are published in the bundle.`);
    }
  }
  const serverKey = value('GOOGLE_MAPS_SERVER_KEY');
  if (serverKey && serverKey === key) {
    errors.push('The browser key is the server key. Use a separate, referrer-restricted key.');
  }

  return { errors, warnings };
}
