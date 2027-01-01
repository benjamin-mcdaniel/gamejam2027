import { defineConfig } from '@playwright/test';
export default defineConfig({
  testDir: 'e2e', timeout: 45_000, workers: 1, retries: process.env.CI ? 1 : 0,
  use: {
    baseURL: 'http://localhost:8787', viewport: { width: 1280, height: 720 }, screenshot: 'only-on-failure',
    channel: process.env.CI ? undefined : 'chrome',
    launchOptions: { args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] },
  },
  webServer: { command: 'npm run serve', url: 'http://localhost:8787/play/', reuseExistingServer: !process.env.CI, timeout: 90_000 },
});
