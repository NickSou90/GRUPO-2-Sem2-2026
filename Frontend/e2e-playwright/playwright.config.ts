import { defineConfig, devices } from '@playwright/test';
import 'dotenv/config';

/**
 * E2E de MediSync contra la app web Flutter real (puerto 3000, origen permitido
 * por CORS en el backend) y el backend real. Sin dobles de red.
 *
 * workers: 1 y fullyParallel: false — los specs comparten el mundo E2E y corren
 * en orden alfabético de archivo (pw2-alta → pw2-ciclo → pw2-orden).
 */
export default defineConfig({
  testDir: './tests',
  fullyParallel: false,
  workers: 1,
  retries: 0,
  timeout: 5 * 60_000,
  expect: { timeout: 20_000 },
  reporter: [['list'], ['html', { open: 'never' }]],
  outputDir: 'test-results',
  use: {
    baseURL: process.env.E2E_BASE_URL ?? 'http://localhost:3000',
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
    acceptDownloads: true,
    locale: 'es-UY',
    timezoneId: 'America/Montevideo',
    actionTimeout: 20_000,
    navigationTimeout: 60_000,
    viewport: { width: 1440, height: 900 },
  },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'], viewport: { width: 1440, height: 900 } } }],
});
