import TakemyhelpMaps from '../federation/TakemyhelpMaps';

/**
 * Stand-in for the host application, used only for independent local development.
 * Everything comes from environment variables; nothing is hard-coded.
 */
export function DevHost() {
  const token = import.meta.env.VITE_DEV_AUTH_TOKEN;
  return (
    <div style={{ height: '100%' }}>
      <TakemyhelpMaps
        googleMapsApiKey={import.meta.env.VITE_GOOGLE_MAPS_BROWSER_KEY ?? ''}
        mapId={import.meta.env.VITE_GOOGLE_MAPS_MAP_ID}
        apiBaseUrl={import.meta.env.VITE_API_BASE_URL}
        getAuthToken={token ? () => token : undefined}
      />
    </div>
  );
}
