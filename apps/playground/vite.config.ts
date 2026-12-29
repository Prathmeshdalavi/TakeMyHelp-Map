import react from '@vitejs/plugin-react';
import { defineConfig } from 'vite';

// Design sandbox: renders the module's presentational components with CLEARLY LABELLED sample data.
// It loads no Google Maps script and calls no backend.
export default defineConfig({
  plugins: [react()],
  server: { port: 5175, strictPort: true, host: true, allowedHosts: ['.trycloudflare.com'] },
});
