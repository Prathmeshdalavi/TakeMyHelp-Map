// The dashboard side of the integration: its own loader, contract and host API, copied from the host.
import { createElement, useState } from 'react';
import { createRoot } from 'react-dom/client';
import { createMapsContext, createMapsHostApi } from './host/hostApi';
import { loadMapsComponent } from './host/loader';

const record = (window.__maps = { loaded: {}, calls: [], errors: [], changes: [], crashes: [] });
const params = new URLSearchParams(location.search);
const names = (params.get('show') ?? 'LocationPicker,ZoneMap').split(',');
const host = createMapsHostApi();
const context = createMapsContext('OPERATIONS', ['zones.read']);
const zones = [
  { id: 'z1', name: 'Test zone', radiusKm: 5, active: true, latitude: 19, longitude: 72 },
];

function Screen({ name, Remote }) {
  const [value, setValue] = useState({ latitude: 19, longitude: 72 });
  const [selected, setSelected] = useState(null);
  // New functions on every render, as an ordinary dashboard screen would pass them.
  const common = { host, context, onError: (e) => record.errors.push({ name, code: e.code }) };
  return createElement(
    Remote,
    name === 'LocationPicker'
      ? {
          ...common,
          value,
          onChange: (next) => {
            record.changes.push(next);
            setValue(next);
          },
        }
      : {
          ...common,
          zones,
          selectedZoneId: selected,
          onSelectZone: (id) => {
            record.changes.push(id);
            setSelected(id);
          },
        },
  );
}

for (const name of names) {
  try {
    const Remote = await loadMapsComponent(name, `${location.origin}/maps-remote/remoteEntry.js`);
    createRoot(document.getElementById(name), {
      onUncaughtError: (error) => record.crashes.push(String(error)),
    }).render(createElement(Screen, { name, Remote }));
    record.loaded[name] = true;
  } catch (error) {
    record.loaded[name] = `${error.kind}: ${error.message}`;
  }
}
record.done = true;
