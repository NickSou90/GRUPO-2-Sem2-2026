import { expect, test } from '@playwright/test';

import { esperarBackend } from '../harness/e2e_api';
import { entorno, runId } from '../harness/e2e_env';
import { abrirLanding, camposLogin, conCaptura, esperarSinAvisoServidor, texto, URL_LANDING } from '../harness/e2e_ui';

/**
 * T2 — CU 1.1, flujo alternativo: credenciales inválidas (brief PW1 §8).
 * Arrange: solo wake-up del backend; no usa el mundo E2E (corre contra
 * cualquier staging arriba).
 */

/** `detail` del backend (SupabaseAuthIntegration / AuthService), RNF-09. */
const DETALLE_CREDENCIALES_INVALIDAS = 'El correo o la contraseña son incorrectos.';
const BANNER_VALIDACION = 'Ingrese su correo y contraseña para continuar.';
const VALIDACION_CLAVE = 'Ingrese una contraseña.';

test.beforeAll(async () => {
  await esperarBackend();
});

test('[PW1] [e2e] CU 1.1 alternativo: credenciales inválidas muestran el detail del backend', async ({ page }, testInfo) => {
  const env = entorno();
  testInfo.annotations.push({ type: 'runId', description: runId });

  // 1. Landing + tarjeta de login sin el aviso de wake-up.
  await conCaptura(page, testInfo, '1-landing', async () => {
    await abrirLanding(page);
    await esperarSinAvisoServidor(page);
  });

  const { correo, clave, ingresar } = camposLogin(page);

  // 2-3. Correo real del paciente E2E con contraseña incorrecta → 401.
  await conCaptura(page, testInfo, '2-login-incorrecto', async () => {
    await correo.fill(env.credenciales.paciente.email);
    await clave.fill(env.passwordIncorrecta);
    const [respuesta] = await Promise.all([
      page.waitForResponse(
        (r) => r.url().includes('/api/auth/login') && r.request().method() === 'POST',
        { timeout: 60_000 },
      ),
      ingresar.click(),
    ]);
    expect(respuesta.status(), 'El login con contraseña incorrecta debía responder HTTP 401.').toBe(401);
  });

  // 4. RNF-09: el banner muestra el detail del backend verbatim, sin rastros
  //    técnicos, y la URL no se mueve de la landing.
  await conCaptura(page, testInfo, '4-banner-detail', async () => {
    await expect(
      texto(page, DETALLE_CREDENCIALES_INVALIDAS),
      'El banner de error no muestra el detail del backend tal cual.',
    ).toBeVisible();
    for (const rastro of [/exception/i, /stacktrace/i, /\bat [\w.$]+\(/, /HTTP \d{3}/]) {
      await expect(page.getByText(rastro), `Se filtró un rastro técnico (${rastro}) en la pantalla.`).toHaveCount(0);
    }
    await expect(page).toHaveURL(URL_LANDING);
  });

  // 5. Validación local: solo correo y «Ingresar» → banner general o error
  //    del campo (el app valida de las dos formas; se anota cuál apareció).
  await conCaptura(page, testInfo, '5-validacion-local', async () => {
    await clave.fill('');
    await correo.fill(env.credenciales.paciente.email);
    await ingresar.click();
    const bannerGeneral = texto(page, BANNER_VALIDACION);
    const errorCampo = texto(page, VALIDACION_CLAVE);
    await expect(
      bannerGeneral.or(errorCampo).first(),
      `Sin contraseña debía aparecer «${BANNER_VALIDACION}» o «${VALIDACION_CLAVE}».`,
    ).toBeVisible();
    const cual = (await bannerGeneral.isVisible()) ? BANNER_VALIDACION : VALIDACION_CLAVE;
    testInfo.annotations.push({ type: 'validación local', description: `Apareció: «${cual}»` });
    await expect(page).toHaveURL(URL_LANDING);
  });
});
