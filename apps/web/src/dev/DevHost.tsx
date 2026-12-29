import { useState } from 'react';
import type { LatLng, MapsHostApi, MapsHostContext, ZoneShape } from '../host/contract';
import LocationPicker from '../host/LocationPicker';
import ZoneMap from '../host/ZoneMap';

/**
 * Stand-in for the admin dashboard, for local development only. All data below is SAMPLE data and the
 * host API answers from memory: nothing here talks to a backend or holds a credential.
 */
const context: MapsHostContext = {
  contractVersion: 1,
  role: 'ADMIN',
  permissions: [],
  locale: 'en-IN',
};

const sampleHost: MapsHostApi = {
  get: <T,>() => Promise.resolve({ serviceable: true, zone: { city: 'Sample city' } } as T),
};

const sampleZones: ZoneShape[] = [
  {
    id: 'a',
    name: 'Sample zone A',
    latitude: 19.076,
    longitude: 72.877,
    radiusKm: 3,
    active: true,
  },
  {
    id: 'b',
    name: 'Sample zone B',
    latitude: 19.12,
    longitude: 72.9,
    radiusKm: 2,
    active: false,
  },
];

export function DevHost() {
  const [value, setValue] = useState<LatLng | null>(null);
  const [selected, setSelected] = useState<string | null>(null);
  return (
    <main style={{ maxWidth: 900, margin: '0 auto', padding: 16, fontFamily: 'system-ui' }}>
      <p>Development preview with sample data.</p>
      <h2>LocationPicker</h2>
      <LocationPicker
        host={sampleHost}
        context={context}
        value={value}
        onChange={setValue}
        onError={(e) => console.warn(e.code, e.message)}
      />
      <h2>ZoneMap</h2>
      <ZoneMap
        host={sampleHost}
        context={context}
        zones={sampleZones}
        selectedZoneId={selected}
        onSelectZone={setSelected}
        onError={(e) => console.warn(e.code, e.message)}
      />
    </main>
  );
}
