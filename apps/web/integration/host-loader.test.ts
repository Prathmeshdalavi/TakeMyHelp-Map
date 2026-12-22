/**
 * The dashboard's real loader, contract and host API against the built remote, in a real browser.
 *
 * Needs HOST_APP_DIR (a checkout of the main application, only read) and an installed Chrome or Edge.
 * No Google key: the remote is built with the CI placeholder, and nothing leaves this machine.
 */
import { execFileSync } from 'node:child_process';
import { cpSync, existsSync, mkdirSync, readFileSync, rmSync } from 'node:fs';
import { createServer, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { createRequire } from 'node:module';
import { extname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { chromium, type Browser, type BrowserContext, type Page } from 'playwright-core';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';

const web = fileURLToPath(new URL('..', import.meta.url));
const work = join(web, 'integration', '.tmp');
const remoteDir = join(work, 'remote');
const hostDir = join(work, 'dashboard');
const TYPES: Record<string, string> = {
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.css': 'text/css',
};

/** Runs Vite as a build would: in its own process, without the test runner's environment. */
function build(cwd: string, args: string[]) {
  const vite = join(createRequire(import.meta.url).resolve('vite/package.json'), '../bin/vite.js');
  const env = Object.fromEntries(
    Object.entries(process.env).filter(
      ([name]) => !/^(VITE|VITEST|NODE_ENV|MODE|DEV|PROD)/.test(name),
    ),
  );
  execFileSync(process.execPath, [vite, 'build', ...args], {
    cwd,
    stdio: 'pipe',
    env: {
      ...env,
      MAPS_CI_BUILD: 'true',
      VITE_GOOGLE_MAPS_BROWSER_KEY: 'ci-build-only',
      VITE_GOOGLE_MAPS_MAP_ID: 'ci-build-only',
    },
  });
}

interface Record_ {
  done?: boolean;
  loaded: Record<string, true | string>;
  calls: { path: string; query: Record<string, number> }[];
  errors: { name: string; code: string }[];
  changes: unknown[];
  crashes: string[];
}

let server: Server;
let browser: Browser;
let origin: string;
let headers: Record<string, string>;
let relaxedCsp: string;
const contexts: BrowserContext[] = [];

beforeAll(async () => {
  const app = process.env.HOST_APP_DIR;
  if (!app || !existsSync(join(app, 'admin-web/src/features/maps/loader.ts'))) {
    throw new Error('Set HOST_APP_DIR to a checkout of the main application.');
  }
  rmSync(work, { recursive: true, force: true });
  mkdirSync(join(work, 'source', 'host'), { recursive: true });
  cpSync(join(web, 'integration', 'harness'), join(work, 'source'), { recursive: true });
  for (const file of ['loader.ts', 'contract.ts', 'hostApi.ts']) {
    cpSync(join(app, 'admin-web/src/features/maps', file), join(work, 'source', 'host', file));
  }
  cpSync(join(app, 'admin-web/security-headers.ts'), join(work, 'security-headers.ts'));
  const policy = await import(pathToFileURL(join(work, 'security-headers.ts')).href);
  headers = policy.SECURITY_HEADERS;
  relaxedCsp = policy.contentSecurityPolicy({ googleMaps: true });

  build(web, ['--outDir', remoteDir, '--emptyOutDir']);
  build(join(work, 'source'), []);

  server = createServer((request, response) => {
    const path = new URL(request.url ?? '/', 'http://local').pathname;
    const file = path.startsWith('/maps-remote/')
      ? resolve(remoteDir, path.slice('/maps-remote/'.length))
      : resolve(hostDir, path === '/' ? 'index.html' : path.slice(1));
    const csp = request.url?.includes('csp=google')
      ? relaxedCsp
      : headers['Content-Security-Policy'];
    if (!file.startsWith(work) || !existsSync(file)) {
      response.writeHead(404).end();
      return;
    }
    response
      .writeHead(200, {
        ...headers,
        'Content-Security-Policy': csp,
        'Content-Type': TYPES[extname(file)] ?? 'application/octet-stream',
      })
      .end(readFileSync(file));
  });
  await new Promise<void>((done) => server.listen(0, '127.0.0.1', done));
  origin = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
  browser = await chromium.launch({
    channel: process.env.BROWSER_CHANNEL ?? (process.platform === 'win32' ? 'msedge' : 'chrome'),
  });
});

afterEach(async () => {
  await Promise.all(contexts.splice(0).map((c) => c.close()));
});

afterAll(async () => {
  await browser?.close();
  server?.close();
  rmSync(work, { recursive: true, force: true });
});

interface Options {
  query?: string;
  location?: boolean;
  /** Keeps Google's script request open until the returned `failScript` is called. */
  holdScript?: boolean;
}

async function open({ query = '', location = false, holdScript = false }: Options = {}) {
  const context = await browser.newContext(
    location
      ? { geolocation: { latitude: 18.5, longitude: 73.8 }, permissions: ['geolocation'] }
      : {},
  );
  contexts.push(context);
  const external: string[] = [];
  const missing: string[] = [];
  const held: (() => Promise<void>)[] = [];
  // Nothing may leave the machine: every other host is answered here.
  await context.route(
    (url) => url.origin !== origin,
    async (route) => {
      external.push(new URL(route.request().url()).origin);
      if (holdScript) held.push(() => route.abort());
      else await route.abort();
    },
  );
  const page = await context.newPage();
  page.on('response', (r) => {
    if (r.status() >= 400 && !r.url().endsWith('/favicon.ico')) missing.push(r.url());
  });
  await page.goto(`${origin}/?${query}`);
  await page.waitForFunction(() => (window as unknown as { __maps?: Record_ }).__maps?.done);
  const failScript = () => Promise.all(held.splice(0).map((fail) => fail()));
  return { page, external, missing, failScript, held };
}

const record = (page: Page) =>
  page.evaluate(() => (window as unknown as { __maps: Record_ }).__maps);
const settle = (page: Page) => page.waitForTimeout(750);
const mapErrors = async (page: Page, name: string) =>
  (await record(page)).errors.filter((e) => e.name === name && e.code === 'MAP_LOAD_FAILED').length;
const picker = (page: Page) => page.locator('#LocationPicker');
const zoneMap = (page: Page) => page.locator('#ZoneMap');

async function enter(page: Page, text: string) {
  await picker(page).getByLabel('Search by coordinates').fill(text);
  await picker(page).getByRole('button', { name: 'Go' }).click();
}

describe('loading from /maps-remote/', () => {
  it('loads both components, with every file found and nothing fetched from outside', async () => {
    const { page, external, missing } = await open();
    await settle(page);
    const state = await record(page);
    expect(state.loaded).toEqual({ LocationPicker: true, ZoneMap: true });
    expect(state.crashes).toEqual([]);
    expect(missing).toEqual([]);
    expect(external).toEqual([]);
  });

  it('reports the blocked map once for each component', async () => {
    const { page } = await open();
    await picker(page).getByText('The map could not load').waitFor();
    await zoneMap(page).getByText('The map could not load').waitFor();
    await settle(page);
    expect(await mapErrors(page, 'LocationPicker')).toBe(1);
    expect(await mapErrors(page, 'ZoneMap')).toBe(1);
  });
});

describe('a slow Google script that then fails', () => {
  it.each(['LocationPicker', 'LocationPicker,ZoneMap', 'ZoneMap'])(
    'reports once per component however often the screen re-renders (%s)',
    async (show) => {
      const { page, failScript, held } = await open({
        query: `show=${show}&csp=google`,
        holdScript: true,
      });
      await expect.poll(() => held.length).toBeGreaterThan(0);
      for (let i = 0; i < 4; i++) {
        if (show.includes('LocationPicker')) await enter(page, `19.${i}, 72.${i}`);
        else
          await zoneMap(page)
            .getByRole('button', { name: /Test zone/ })
            .click();
      }
      await failScript();
      await settle(page);
      for (const name of show.split(',')) expect(await mapErrors(page, name), name).toBe(1);
    },
  );

  it('reports once more for each retry', async () => {
    const { page } = await open({ query: 'show=ZoneMap' });
    await zoneMap(page).getByRole('button', { name: 'Try again' }).click();
    await settle(page);
    expect(await mapErrors(page, 'ZoneMap')).toBe(2);
  });
});

describe('interaction and coverage', () => {
  it('reads coverage through the host API and reports typed coordinates', async () => {
    const { page } = await open();
    await picker(page).getByText('Serviceable · Mumbai').waitFor();
    await enter(page, '18.52, 73.85');
    await picker(page).getByText('18.52000, 73.85000').waitFor();
    await settle(page);
    const state = await record(page);
    expect(state.changes).toEqual([{ latitude: 18.52, longitude: 73.85 }]);
    expect(state.calls.map((c) => [c.path, c.query.latitude])).toEqual([
      ['/admin/zones/lookup', 19],
      ['/admin/zones/lookup', 18.52],
    ]);
  });

  it('falls back to the public check without zone permission', async () => {
    const { page } = await open({ query: 'api=no-zone-permission' });
    await picker(page).getByText('· Serviceable', { exact: false }).waitFor();
    expect((await record(page)).calls.map((c) => c.path)).toEqual([
      '/admin/zones/lookup',
      '/zones/check',
    ]);
  });

  it('says when coverage cannot be read and passes the host error on once', async () => {
    const { page } = await open({ query: 'api=down' });
    await picker(page).getByText('Service area could not be checked').waitFor();
    await settle(page);
    const codes = (await record(page)).errors.filter((e) => e.code === 'FORBIDDEN');
    expect(codes).toEqual([{ name: 'LocationPicker', code: 'FORBIDDEN' }]);
  });

  it('selects and clears a zone', async () => {
    const { page } = await open();
    const zone = zoneMap(page).getByRole('button', { name: /Test zone/ });
    await zone.click();
    expect(await zone.getAttribute('aria-pressed')).toBe('true');
    await zone.click();
    expect((await record(page)).changes).toEqual(['z1', null]);
  });

  it('reports the device position when allowed', async () => {
    const { page } = await open({ location: true });
    await picker(page).getByRole('button', { name: 'Use my location' }).click();
    await picker(page).getByText('18.50000, 73.80000').waitFor();
    expect((await record(page)).changes).toEqual([{ latitude: 18.5, longitude: 73.8 }]);
  });

  it('reports a refused location once and changes nothing', async () => {
    const { page } = await open();
    await picker(page).getByRole('button', { name: 'Use my location' }).click();
    await expect
      .poll(async () =>
        (await record(page)).errors.filter((e) => e.code === 'LOCATION_UNAVAILABLE'),
      )
      .toHaveLength(1);
    expect((await record(page)).changes).toEqual([]);
  });
});

describe('style isolation', () => {
  const sample = (page: Page) =>
    page.evaluate(() =>
      [...document.querySelectorAll('#dashboard, #dashboard *')].map((element) => {
        const style = getComputedStyle(element);
        return [...style].map((p) => `${p}:${style.getPropertyValue(p)}`).join(';');
      }),
    );

  it('loads the remote stylesheet without changing dashboard elements', async () => {
    const before = await open({ query: 'show=' });
    const untouched = await sample(before.page);
    const after = await open();
    const sheets = await after.page.evaluate(() =>
      [...document.querySelectorAll<HTMLLinkElement>('link[rel=stylesheet]')].map(
        (l) => new URL(l.href).pathname,
      ),
    );
    expect(sheets.some((s) => s.startsWith('/maps-remote/assets/'))).toBe(true);
    expect(await sample(after.page)).toEqual(untouched);
  });
});
