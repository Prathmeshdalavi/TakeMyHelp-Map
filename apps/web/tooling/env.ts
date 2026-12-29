/**
 * Environment rules for every build of the remote, in any Vite mode. Messages name variables, never values.
 */
import {
  browserKeyProblem,
  CI_PLACEHOLDER,
  describeProblem,
  mapIdProblem,
} from '../src/config/rules.ts';

export interface BuildEnvReport {
  errors: string[];
  warnings: string[];
}

/** The only `VITE_` variables a build may see. Anything else prefixed `VITE_` can reach the bundle. */
export const ALLOWED_VITE_VARIABLES = [
  'VITE_GOOGLE_MAPS_BROWSER_KEY',
  'VITE_GOOGLE_MAPS_MAP_ID',
] as const;
const [KEY, MAP_ID] = ALLOWED_VITE_VARIABLES;
const GOOGLE_KEY = /AIza[0-9A-Za-z_-]{35}/;

export function validateBuildEnv(env: Record<string, string | undefined>): BuildEnvReport {
  const errors: string[] = [];
  const warnings: string[] = [];
  const value = (name: string) => env[name] ?? '';

  // Lets CI compile the remote without credentials. In a CI build both settings must be exactly the
  // placeholder, so such a build never carries a real value. Its image is labelled and refused for release.
  const flag = value('MAPS_CI_BUILD');
  if (flag && flag !== 'true') errors.push('MAPS_CI_BUILD must be unset or exactly "true".');
  const ciBuild = flag === 'true';

  for (const [name, check] of [
    [KEY, browserKeyProblem],
    [MAP_ID, mapIdProblem],
  ] as const) {
    if (ciBuild) {
      if (value(name) === CI_PLACEHOLDER) {
        warnings.push(`${name} is the CI placeholder. This build must not be deployed.`);
      } else {
        errors.push(`${name} must be exactly "${CI_PLACEHOLDER}" in a CI build.`);
      }
      continue;
    }
    const problem = check(value(name));
    if (problem) errors.push(describeProblem(name, problem));
  }

  // Only available when the build runs where the server key is set; Docker builds do not receive it.
  const serverKey = value('GOOGLE_MAPS_SERVER_KEY').trim();
  for (const name of Object.keys(env)) {
    if (!name.startsWith('VITE_') || !value(name)) continue;
    if (!(ALLOWED_VITE_VARIABLES as readonly string[]).includes(name)) {
      errors.push(
        `${name} is not an approved browser variable: VITE_ variables are published in the bundle.`,
      );
    }
    if (serverKey && value(name).includes(serverKey)) {
      errors.push(`${name} holds the server key. Use a separate, referrer-restricted browser key.`);
    }
    if (name !== KEY && GOOGLE_KEY.test(value(name))) {
      errors.push(`${name} holds a Google API key. Only ${KEY} may.`);
    }
  }

  return { errors, warnings };
}
