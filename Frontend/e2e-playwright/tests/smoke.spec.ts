import { expect, test } from '@playwright/test';

import { TEXTOS, texto, URL_LANDING } from '../harness/e2e_ui';

/**
 * Smoke de semántica (brief PW1 §4.4, M0): verifica que la app Flutter web
 * expone su árbol de accesibilidad. No necesita backend ni cuentas.
 * El `ariaSnapshot` va al log para calibrar selectores.
 */
test('[PW1] [smoke] la landing expone la semántica de Flutter', async ({ page }, testInfo) => {
  // baseURL = E2E_BASE_URL (playwright.config.ts): el smoke no exige cuentas.
  await page.goto('/');
  await page.waitForURL(URL_LANDING, { timeout: 60_000 });

  await expect(
    texto(page, TEXTOS.tarjetaLoginTitulo),
    'No se ve «Iniciar Sesión»: ¿el app se levantó con --dart-define=E2E_SEMANTICS=true?',
  ).toBeVisible({ timeout: 60_000 });

  const snapshot = await page.locator('body').ariaSnapshot();
  console.log(`--- ariaSnapshot de la landing ---\n${snapshot}`);
  await testInfo.attach('ariaSnapshot-landing.yml', { body: snapshot, contentType: 'text/yaml' });

  await expect(texto(page, TEXTOS.heroTitulo)).toBeVisible();
  await expect(page.getByLabel(TEXTOS.etiquetaCorreo, { exact: true })).toBeVisible();
  await expect(page.getByLabel(TEXTOS.etiquetaClave, { exact: true })).toBeVisible();
  await expect(page.getByRole('button', { name: TEXTOS.botonIngresar, exact: true })).toBeVisible();
});
