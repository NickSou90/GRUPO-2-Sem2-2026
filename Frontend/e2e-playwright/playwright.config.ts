import { defineConfig, devices } from '@playwright/test';
import { config as cargarDotenv } from 'dotenv';

cargarDotenv();

/**
 * Suite E2E de MediSync (briefs PW1/PW2): Chromium contra la app web Flutter
 * real (puerto 3000, origen permitido por CORS) y el backend real.
 * Sin dobles de red: nada se mockea.
 */
export default defineConfig({
  testDir: './tests',
  fullyParallel: false,
  workers: 1,
  retries: 0,
  // El T1 completo (wake-up + login + wizard + cancelación) lleva minutos.
  timeout: 5 * 60_000,
  expect: { timeout: 30_000 },
  reporter: [['list'], ['html', { open: 'never' }]],
  outputDir: 'test-results',
  use: {
    baseURL: process.env.E2E_BASE_URL ?? 'http://localhost:3000',
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
    actionTimeout: 30_000,
    navigationTimeout: 60_000,
    locale: 'es-UY',
    timezoneId: 'America/Montevideo',
  },
  projects: [
    {
      name: 'chromium',
      // Ancho de escritorio: la navbar del paciente muestra sus opciones
      // extendidas (sin el menú compacto «Abrir navegación»).
      use: { ...devices['Desktop Chrome'], viewport: { width: 1440, height: 900 } },
    },
  ],
});
