/**
 * What counts as a usable browser key and Map ID. The one definition shared by the runtime validator
 * (`./env.ts`) and the production build check (`../../tooling/env.ts`).
 */

/** The only stand-in a CI build check may use. See `MAPS_CI_BUILD` in the build check. */
export const CI_PLACEHOLDER = 'ci-build-only';

const PLACEHOLDER =
  /your[-_ ]|change[-_ ]?me|replace[-_ ]?me|placeholder|dummy|fake|example|ci[-_]build|^<.*>$|^x+$/i;

export type ValueProblem = 'missing' | 'whitespace' | 'placeholder' | 'demo' | 'format';

/** Values are judged exactly as given: what would be shipped is what is checked. */
export function browserKeyProblem(key: string): ValueProblem | null {
  if (key !== key.trim()) return 'whitespace';
  if (!key) return 'missing';
  if (/demo/i.test(key)) return 'demo';
  // A long run of one character is a hand-typed stand-in, not a generated key.
  if (PLACEHOLDER.test(key) || /(.)\1{9,}/.test(key)) return 'placeholder';
  // Google API keys are "AIza" and 35 more characters.
  if (!/^AIza[0-9A-Za-z_-]{35}$/.test(key)) return 'format';
  return null;
}

export function mapIdProblem(mapId: string): ValueProblem | null {
  if (mapId !== mapId.trim()) return 'whitespace';
  if (!mapId) return 'missing';
  if (/demo/i.test(mapId)) return 'demo';
  if (PLACEHOLDER.test(mapId) || /(^|[-_])test([-_]|$)/i.test(mapId)) return 'placeholder';
  // Google does not publish the format; this only catches values that cannot be an ID.
  if (!/^[A-Za-z0-9_-]{8,64}$/.test(mapId)) return 'format';
  return null;
}

const REASONS: Record<ValueProblem, string> = {
  missing: 'is not set',
  whitespace: 'has leading or trailing whitespace',
  placeholder: 'holds a placeholder or dummy value',
  demo: 'holds a demo value, which is for testing only',
  format: 'does not have the expected format',
};

/** A message naming the variable and the reason, never the value. */
export const describeProblem = (name: string, problem: ValueProblem) =>
  `${name} ${REASONS[problem]}.`;
