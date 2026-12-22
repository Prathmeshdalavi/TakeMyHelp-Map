import { federation } from '@module-federation/vite';
import react from '@vitejs/plugin-react';
import { defineConfig } from 'vitest/config';

const REMOTE_NAME = 'takemyhelp_maps';

export default defineConfig({
  plugins: [
    react(),
    federation({
      name: REMOTE_NAME,
      filename: 'remoteEntry.js',
      exposes: {
        // The only public surface of this micro-frontend.
        './TakemyhelpMaps': './src/federation/TakemyhelpMaps.tsx',
      },
      shared: {
        react: { singleton: true, requiredVersion: '^19.0.0' },
        'react-dom': { singleton: true, requiredVersion: '^19.0.0' },
      },
      dts: false,
    }),
  ],
  server: { port: 5174, strictPort: true, allowedHosts: ['.trycloudflare.com'] },
  preview: { port: 5174, strictPort: true },
  build: { target: 'esnext', sourcemap: true },
  test: {
    environment: 'jsdom',
    globals: true,
    setupFiles: ['./src/test/setup.ts'],
    include: ['src/**/*.test.{ts,tsx}', '../../packages/*/src/**/*.test.{ts,tsx}'],
  },
});
