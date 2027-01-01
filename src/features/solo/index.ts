import type { Feature } from '..';

export const solo: Feature = {
  id: 'solo', label: 'Play solo', hint: 'Walk around a test room', backing: 'T-01', on: true,
  open: app => void app.enterRoom(),
};
