import { describe, expect, it } from 'vitest';
import { defaultMapExpert } from './experts';

describe('defaultMapExpert', () => {
  it('only exposes fields present in the response', () => {
    const vm = defaultMapExpert({
      id: 7,
      name: 'Asha',
      distanceMeters: 1500,
      availabilityStatus: 'AVAILABLE',
    });
    expect(vm).toMatchObject({ id: '7', name: 'Asha', distanceKm: 1.5, availability: 'available' });
    expect(vm.rating).toBeUndefined();
    expect(vm.avatarUrl).toBeUndefined();
  });
  it('never invents coordinates', () => {
    expect(JSON.stringify(defaultMapExpert({ id: 1, name: 'X' }))).not.toMatch(/lat|lng/i);
  });
});
