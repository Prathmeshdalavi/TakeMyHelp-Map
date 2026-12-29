// Finds credentials in text that is about to be published or committed. Reports the kind, never the value.
const PATTERNS = [
  ['a Google API key', /AIza[0-9A-Za-z_-]{35}/g],
  ['a private key', /-----BEGIN [A-Z ]*PRIVATE KEY-----/g],
  ['a GitHub token', /ghp_[0-9A-Za-z]{36}/g],
  ['an AWS access key', /AKIA[0-9A-Z]{16}/g],
];

/**
 * @param {string} text
 * @param {{ allowed?: string | undefined, serverKey?: string | undefined }} [options] `allowed` is the one
 *   value that may appear; `serverKey` must not appear in any form.
 * @returns {string[]} what was found
 */
export function findCredentials(text, { allowed, serverKey } = {}) {
  const found = [];
  for (const [kind, pattern] of PATTERNS) {
    if ((text.match(pattern) ?? []).some((match) => match !== allowed)) found.push(kind);
  }
  if (serverKey && text.includes(serverKey)) found.push('the server key');
  return found;
}
