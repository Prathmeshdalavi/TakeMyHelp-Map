/// <reference types="vite/client" />

interface ImportMetaEnv {
  readonly VITE_GOOGLE_MAPS_BROWSER_KEY?: string;
  readonly VITE_GOOGLE_MAPS_MAP_ID?: string;
  readonly VITE_API_BASE_URL?: string;
  readonly VITE_DEV_AUTH_TOKEN?: string;
}
interface ImportMeta {
  readonly env: ImportMetaEnv;
}
