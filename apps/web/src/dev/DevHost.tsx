import { useMemo } from 'react';
import { validateEnv } from '../config/env';
import TakemyhelpMaps from '../federation/TakemyhelpMaps';

/**
 * Stand-in for the host application, used only for independent local development.
 * Everything comes from validated environment variables; nothing is hard-coded.
 */
export function DevHost() {
  const { env, errors, warnings } = useMemo(() => {
    const report = validateEnv(import.meta.env as Record<string, string | undefined>, {
      production: import.meta.env.PROD,
    });
    report.errors.forEach((m) => console.error(`[takemyhelp-maps] ${m}`));
    report.warnings.forEach((m) => console.warn(`[takemyhelp-maps] ${m}`));
    return report;
  }, []);
  void errors;
  void warnings;
  const token = env.devAuthToken;
  return (
    <div style={{ height: '100%' }}>
      <TakemyhelpMaps
        googleMapsApiKey={env.googleMapsKey}
        mapId={env.mapId}
        apiBaseUrl={env.apiBaseUrl}
        getAuthToken={token ? () => token : undefined}
      />
    </div>
  );
}
