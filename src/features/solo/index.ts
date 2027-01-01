import type { Feature } from '..';

export const solo: Feature = {
  id: 'solo', label: 'Play solo', hint: 'Move around a test meadow', backing: 'T-01', on: true,
  open: app => void app.enterRoom(),
};
