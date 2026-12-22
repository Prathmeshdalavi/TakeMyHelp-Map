// Fails the build if the production output contains anything that must not be published.
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import { loadEnv } from 'vite';
import { findCredentials } from './credentials.mjs';

const dist = fileURLToPath(new URL('../dist/', import.meta.url));
const list = (dir) =>
  readdirSync(dir).flatMap((name) => {
    const path = join(dir, name);
    return statSync(path).isDirectory() ? list(path) : [path];
  });

const files = list(dist).map((path) => ({
  name: relative(dist, path).replaceAll('\\', '/'),
  text: readFileSync(path, 'utf8'),
}));
const problems = [];

const entry = files.find((f) => f.name === 'remoteEntry.js');
if (!entry) problems.push('remoteEntry.js is missing');
else {
  const exposed = [...new Set(entry.text.match(/(?<=["'`])\.\/[A-Za-z]+(?=["'`])/g) ?? [])].sort();
  const expected = ['./LocationPicker', './ZoneMap', './manifest'];
  for (const name of expected) if (!exposed.includes(name)) problems.push(`${name} is not exposed`);
  if (exposed.includes('./TakemyhelpMaps')) problems.push('the legacy expose is published');
}

const forbidden = [
  // preview page and its sample data
  'Sample zone',
  'Sample city',
  'Development preview',
  // the earlier full-screen experience and direct web-service calls
  'routes.googleapis.com',
  'places.googleapis.com',
  'AutocompleteSuggestion',
  'nearby-experts',
  // authentication and server configuration
  'getAuthToken',
  'Authorization',
  'GOOGLE_MAPS_SERVER_KEY',
  'VITE_DEV_AUTH_TOKEN',
  'sourceMappingURL=',
];

for (const file of files) {
  if (file.name !== 'remoteEntry.js' && !file.name.startsWith('assets/')) {
    problems.push(`unexpected file ${file.name}`);
  }
  if (/\.(map|html)$/.test(file.name)) problems.push(`${file.name} must not be published`);
  for (const text of forbidden) {
    if (file.text.includes(text)) problems.push(`"${text}" found in ${file.name}`);
  }
}

// Only the browser key this build was given may appear. Values are never printed.
const web = fileURLToPath(new URL('../', import.meta.url));
const env = { ...process.env, ...loadEnv('production', web, 'VITE_') };
for (const file of files) {
  for (const found of findCredentials(file.text, {
    allowed: env.VITE_GOOGLE_MAPS_BROWSER_KEY?.trim(),
    serverKey: process.env.GOOGLE_MAPS_SERVER_KEY?.trim(),
  })) {
    problems.push(`${found} in ${file.name}`);
  }
}

if (problems.length > 0) {
  console.error(`Production output check failed:\n- ${problems.join('\n- ')}`);
  process.exit(1);
}
console.log(`Production output check passed (${files.length} files).`);
