import { federation } from '@module-federation/vite';
import { fileURLToPath } from 'node:url';

const here = (path) => fileURLToPath(new URL(path, import.meta.url));

// The dashboard's federation settings (admin-web/vite.config.ts).
export default {
  root: here('.'),
  logLevel: 'error',
  resolve: { alias: { '@/api/client': here('./api-client.js') } },
  plugins: [
    federation({
      name: 'takemyhelp_admin',
      remotes: {},
      dts: false,
      shared: {
        react: { singleton: true, requiredVersion: '^18.3.1' },
        'react-dom': { singleton: true, requiredVersion: '^18.3.1' },
      },
    }),
  ],
  build: { target: 'esnext', outDir: here('../dashboard'), emptyOutDir: true },
};
