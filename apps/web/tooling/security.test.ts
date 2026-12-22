// @vitest-environment node
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { findCredentials } from '../scripts/credentials.mjs';

const root = fileURLToPath(new URL('../../../', import.meta.url));
const read = (path: string) => readFileSync(join(root, path), 'utf8').replace(/\r\n/g, '\n');
const tracked = execFileSync(
  'git',
  ['ls-files', '--cached', '--others', '--exclude-standard', '-z'],
  {
    cwd: root,
    encoding: 'utf8',
  },
)
  .split('\0')
  .filter(Boolean);
const KEY = `AIza${'Ab1_-'.repeat(7)}`;

describe('credential detection', () => {
  it('finds a key, but not the one that is allowed', () => {
    expect(findCredentials(`k="${KEY}"`)).toEqual(['a Google API key']);
    expect(findCredentials(`k="${KEY}"`, { allowed: KEY })).toEqual([]);
    expect(findCredentials('s=abc123', { serverKey: 'abc123' })).toEqual(['the server key']);
  });
});

describe('repository', () => {
  it('holds no credentials', () => {
    const found = tracked.flatMap((path) => {
      let text: string;
      try {
        text = readFileSync(join(root, path), 'utf8');
      } catch {
        return []; // deleted in the working tree
      }
      return findCredentials(text).map((kind) => `${kind} in ${path}`);
    });
    expect(found).toEqual([]);
  });

  it('tracks no local configuration or signing files', () => {
    const secretFiles =
      /(^|\/)(\.env(\.(?!example$)[^/]*)?|local\.properties|Secrets\.xcconfig|key\.properties)$|\.(jks|keystore|p12|pem)$/;
    expect(tracked.filter((path) => secretFiles.test(path))).toEqual([]);
  });

  it('leaves values in .env examples empty', () => {
    const examples = tracked.filter((path) => path.endsWith('.env.example'));
    expect(examples.length).toBeGreaterThan(0);
    for (const path of examples) {
      const lines = read(path)
        .split('\n')
        .filter((line) => line.trim() && !line.startsWith('#'));
      for (const line of lines) expect(line, path).toMatch(/^VITE_GOOGLE_MAPS_[A-Z_]+=$/);
    }
  });
});

describe('Docker and CI', () => {
  const dockerfile = read('apps/web/Dockerfile');
  const workflow = read('.github/workflows/ci.yml');

  it('gives the image build only public values', () => {
    const args = [...dockerfile.matchAll(/^ARG\s+(\S+)/gm)].map((m) => m[1]);
    expect(args).toEqual([
      'VITE_GOOGLE_MAPS_BROWSER_KEY',
      'VITE_GOOGLE_MAPS_MAP_ID',
      'MAPS_CI_BUILD',
      // Again in the final stage, only to label the image.
      'MAPS_CI_BUILD',
    ]);
    expect(dockerfile).toContain('LABEL com.takemyhelp.maps.ci-build="${MAPS_CI_BUILD}"');
    expect(dockerfile).not.toMatch(/SERVER_KEY|^ENV\s/m);
  });

  it('keeps local configuration out of the build context', () => {
    const ignored = read('.dockerignore').split('\n');
    for (const rule of [
      '**/.env',
      '**/.env.*',
      '**/local.properties',
      '**/Secrets.xcconfig',
      '**/*.jks',
      '**/*.keystore',
      '**/*.pem',
      '**/*.key',
      '**/.npmrc',
      '**/google-services.json',
      '**/GoogleService-Info.plist',
      '**/*service-account*.json',
    ]) {
      expect(ignored).toContain(rule);
    }
  });

  it('lets only CI skip the release check', () => {
    expect(workflow.match(/--allow-ci/g)).toHaveLength(1);
    expect(workflow).toContain('test "$status" -eq 3');
  });

  it('passes build arguments by name and never dumps the environment', () => {
    expect(workflow).not.toMatch(/--build-arg\s+\S+=/);
    expect(workflow).not.toMatch(/set -[a-z]*x|printenv|\$\{?(VITE_|GOOGLE_MAPS|MAPS_)/);
    expect(workflow).not.toContain('secrets.');
  });
});
