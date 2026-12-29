// Stands in for the dashboard's authenticated client (`@/api/client`). No network, no token.
export class ApiError extends Error {
  constructor(status, code, message) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

const mode = new URLSearchParams(location.search).get('api') ?? 'ok';

export const api = {
  async get(path, query) {
    window.__maps.calls.push({ path, query });
    const refused = () => new ApiError(403, 'FORBIDDEN', 'You may not read that.');
    if (mode === 'down') throw refused();
    if (path === '/admin/zones/lookup') {
      if (mode === 'no-zone-permission') throw refused();
      return { serviceable: true, zone: { city: 'Mumbai' } };
    }
    return { serviceable: true };
  },
};
