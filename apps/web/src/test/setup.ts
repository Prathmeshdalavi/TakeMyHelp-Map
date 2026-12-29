import '@testing-library/jest-dom/vitest';
import { beforeEach, vi } from 'vitest';

// Vitest only: nothing that is built or served imports this file. Every test starts with the same fake
// Map ID, so a run does not depend on a local .env.local. Stubbed before each test because tests undo
// their stubs afterwards; a test that needs another value, or none, stubs its own.
beforeEach(() => {
  vi.stubEnv('VITE_GOOGLE_MAPS_MAP_ID', 'setupOnlyMapId01');
});
