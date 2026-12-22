import { federation } from '@module-federation/vite';
import react from '@vitejs/plugin-react';
import { loadEnv } from 'vite';
import { defineConfig } from 'vitest/config';
import { fileURLToPath } from 'node:url';
import { validateBuildEnv } from './tooling/env.ts';

// Name, exposes and React range are fixed by the host: docs/maps-api-contract.md in helper-app.
const REMOTE_NAME = 'maps';

export default defineConfig(({ command, mode }) => {
  // Every build, whatever its mode, can be deployed, so every build is checked. The dev server is not.
  if (command === 'build') {
    // Fail early and loudly: a remote built without its settings would deploy a broken map.
    const root = fileURLToPath(new URL('.', import.meta.url));
    const report = validateBuildEnv({ ...process.env, ...loadEnv(mode, root, 'VITE_') });
    report.warnings.forEach((m) => console.warn(`[takemyhelp-maps] ${m}`));
    if (report.errors.length > 0) {
      throw new Error(`Build refused:\n- ${report.errors.join('\n- ')}`);
    }
  }

  return {
    plugins: [
      react(),
      federation({
        name: REMOTE_NAME,
        filename: 'remoteEntry.js',
        exposes: {
          './manifest': './src/host/manifest.ts',
          './LocationPicker': './src/host/LocationPicker.tsx',
          './ZoneMap': './src/host/ZoneMap.tsx',
        },
        shared: {
          react: { singleton: true, requiredVersion: '^18.3.1' },
          'react-dom': { singleton: true, requiredVersion: '^18.3.1' },
        },
        dts: false,
      }),
    ],
    server: { port: 5174, strictPort: true, allowedHosts: ['.trycloudflare.com'] },
    preview: { port: 5174, strictPort: true },
    build: {
      target: 'esnext',
      sourcemap: false,
      // No index.html: the preview page and its sample data exist on the dev server only.
      rollupOptions: { input: './src/host/manifest.ts' },
    },
    test: {
      environment: 'jsdom',
      globals: true,
      setupFiles: ['./src/test/setup.ts'],
      include: [
        'src/**/*.test.{ts,tsx}',
        'tooling/**/*.test.ts',
        '../../packages/*/src/**/*.test.{ts,tsx}',
      ],
    },
  };
});
