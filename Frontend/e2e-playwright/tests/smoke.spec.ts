import { expect, test } from '@playwright/test';
import { despertarBackend } from '../harness/e2e_api';
import { abrirApp } from '../harness/e2e_ui';

/**
 * Smoke de M0: la landing expone su árbol de semántica (bootstrap por
 * --dart-define=E2E_SEMANTICS=1) y Playwright la lee por roles y textos.
 */
test('[smoke] la landing es accesible por semántica', async ({ page }) => {
  await despertarBackend();
  await abrirApp(page);

  await expect(page.getByText('Iniciar sesión', { exact: true }).first()).toBeVisible();
  await expect(page.getByRole('button', { name: 'Ingresar' })).toBeVisible();

  console.log(await page.locator('body').ariaSnapshot());
});
