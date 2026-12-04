import { expect, test } from '@playwright/test';
import { despertarBackend } from '../harness/e2e_api';
import { entorno, runId } from '../harness/e2e_env';
import { abrirApp, escribir, esperarRespuesta } from '../harness/e2e_ui';

/**
 * PW1 T2 — CU 1.1 flujo alternativo: credenciales inválidas (brief PW1 §8).
 * Arrange: solo wake-up del backend. No usa el mundo E2E: corre contra
 * cualquier staging que esté arriba.
 */

/** `detail` del backend (SupabaseAuthIntegration), RNF-09. */
const DETALLE_CREDENCIALES_INVALIDAS = 'El correo o la contraseña son incorrectos.';
/** Validación local (textos_iniciar_sesion.dart): banner general o error del campo. */
const BANNER_VALIDACION = 'Ingresa tu correo y contraseña para continuar.';
const VALIDACION_CLAVE = 'Ingresa una contraseña.';
/** La landing queda en «/» o «/#/» según cómo cargue el app. */
const URL_LANDING = /:\d+\/(#\/?)?$/;

test.afterEach(async ({}, testInfo) => {
  if (testInfo.status !== testInfo.expectedStatus) {
    console.error(`[runId ${runId}] Falló «${testInfo.title}». Screenshot y trace en ${testInfo.outputDir}`);
  }
});

test('[PW1] [e2e] T2 — credenciales inválidas muestran el detail del backend (CU 1.1 alternativo)', async ({
  page,
}, testInfo) => {
  testInfo.annotations.push({ type: 'runId', description: runId });
  const { cuentas, passwordIncorrecta } = entorno();
  const correo = page.getByRole('textbox', { name: 'Correo electrónico' });
  const clave = page.getByRole('textbox', { name: 'Contraseña' });
  const ingresar = page.getByRole('button', { name: 'Ingresar' });

  await despertarBackend();

  await test.step('① landing con la tarjeta de login', async () => {
    await abrirApp(page);
  });

  await test.step('②③ correo real del paciente E2E + contraseña incorrecta → 401', async () => {
    await escribir(page, correo, cuentas.paciente.email);
    await escribir(page, clave, passwordIncorrecta);
    const login = esperarRespuesta(page, 'POST', '/api/auth/login');
    await ingresar.click();
    expect((await login).status(), 'El login con contraseña incorrecta debía responder HTTP 401.').toBe(401);
  });

  await test.step('④ el banner muestra el detail del backend tal cual, sin rastros técnicos (RNF-09)', async () => {
    await expect(
      page.getByText(DETALLE_CREDENCIALES_INVALIDAS, { exact: true }).first(),
      'El banner de error no muestra el detail del backend tal cual.',
    ).toBeVisible();
    for (const rastro of [/exception/i, /stacktrace/i, /\bat [\w.$]+\(/, /HTTP \d{3}/]) {
      await expect(page.getByText(rastro), `Se filtró un rastro técnico (${rastro}) en la pantalla.`).toHaveCount(0);
    }
    await expect(page).toHaveURL(URL_LANDING);
  });

  await test.step('⑤ validación local: solo el correo y «Ingresar»', async () => {
    // Formulario limpio: se recarga la landing en vez de vaciar la contraseña.
    // Vaciar a teclazos no es confiable en Flutter web: el <input> del DOM se
    // vacía, pero el app puede re-sincronizar el valor desde su propio estado.
    // `goto('/#/')` sobre la misma URL solo cambia el hash y no recarga: hace falta reload.
    await page.reload();
    await abrirApp(page);
    await escribir(page, correo, cuentas.paciente.email);
    await expect(clave).toHaveValue('');
    await ingresar.click();
    // El app valida de las dos formas: banner general o error del campo. Se anota cuál apareció.
    const bannerGeneral = page.getByText(BANNER_VALIDACION, { exact: true }).first();
    const errorCampo = page.getByText(VALIDACION_CLAVE, { exact: true }).first();
    await expect(
      bannerGeneral.or(errorCampo).first(),
      `Sin contraseña debía aparecer «${BANNER_VALIDACION}» o «${VALIDACION_CLAVE}».`,
    ).toBeVisible();
    const cual = (await bannerGeneral.isVisible()) ? BANNER_VALIDACION : VALIDACION_CLAVE;
    testInfo.annotations.push({ type: 'validación local', description: `Apareció: «${cual}»` });
    await expect(page).toHaveURL(URL_LANDING);
  });
});
