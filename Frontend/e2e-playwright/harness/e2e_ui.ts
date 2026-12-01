import { expect, type Locator, type Page, type TestInfo } from '@playwright/test';

import { entorno, runId, type Rol } from './e2e_env';

/**
 * Helpers de UI (brief PW1 §4.3): la app Flutter web se recorre SOLO por el
 * árbol de semántica (roles, labels y textos congelados). Prohibido usar
 * selectores sobre el DOM interno de Flutter (`flt-*`, `flutter-view`),
 * salvo el «plan B» documentado de §4.4, que es opt-in.
 */

/**
 * URL de la landing pública. Verificado con Flutter 3.47: la ruta `/` se
 * queda en `http://host:3000/` (sin `#/`); el hash aparece recién en las
 * subrutas (`/#/paciente`). Se aceptan ambas formas.
 */
export const URL_LANDING = /^[^#]*\/(#\/?)?$/;

/** Textos congelados que comparten los specs (contrato §3.4). */
export const TEXTOS = {
  avisoServidor: 'Conectando con el servidor…',
  heroTitulo: 'Gestión Médica Inteligente y Conectada',
  tarjetaLoginTitulo: 'Iniciar Sesión',
  etiquetaCorreo: 'Correo electrónico',
  etiquetaClave: 'Contraseña',
  botonIngresar: 'Ingresar',
  tituloInicioPaciente: 'Inicio de paciente',
  cerrarSesion: 'Cerrar sesión',
  abrirNavegacion: 'Abrir navegación',
} as const;

/**
 * Locator de un texto visible en el árbol de semántica: Flutter lo expone
 * como texto del DOM o como `aria-label` según el tipo de nodo, así que se
 * aceptan ambas formas.
 */
export function texto(page: Page | Locator, valor: string | RegExp, exacto = true): Locator {
  const opciones = typeof valor === 'string' ? { exact: exacto } : {};
  return page.getByText(valor, opciones).or(page.getByLabel(valor, opciones)).first();
}

/** Botón por su nombre accesible. */
export function boton(page: Page | Locator, nombre: string | RegExp, exacto = true): Locator {
  return page.getByRole('button', typeof nombre === 'string' ? { name: nombre, exact: exacto } : { name: nombre });
}

/**
 * Plan B de §4.4 (solo si `E2E_SEMANTICA_PLAN_B=1`): habilita la semántica
 * tocando el placeholder que Flutter crea para eso. El camino primario es
 * compilar el app con `--dart-define=E2E_SEMANTICS=true`.
 */
async function habilitarSemanticaPlanB(page: Page): Promise<void> {
  if (!entorno().semanticaPlanB) return;
  const placeholder = page.locator('flt-semantics-placeholder');
  await placeholder.waitFor({ state: 'attached', timeout: 60_000 });
  await placeholder.dispatchEvent('click');
}

/** Abre la landing pública (`/#/`) y espera la tarjeta de login. */
export async function abrirLanding(page: Page): Promise<void> {
  await page.goto(entorno().e2eBaseUrl);
  await page.waitForURL(URL_LANDING, { timeout: 60_000 });
  await habilitarSemanticaPlanB(page);
  await expect(
    texto(page, TEXTOS.tarjetaLoginTitulo),
    'La tarjeta de login «Iniciar Sesión» no apareció en la landing (¿el app corre con --dart-define=E2E_SEMANTICS=true?).',
  ).toBeVisible({ timeout: 60_000 });
}

/**
 * Espera a que desaparezca el banner global de wake-up (F6): «Conectando con
 * el servidor… La primera conexión puede tardar hasta 2 minutos.»
 */
export async function esperarSinAvisoServidor(page: Page): Promise<void> {
  await expect(
    page.getByText(TEXTOS.avisoServidor, { exact: false }).or(page.getByLabel(TEXTOS.avisoServidor, { exact: false })),
    'El aviso «Conectando con el servidor…» no desapareció en 2 minutos: el backend no responde a la app.',
  ).toHaveCount(0, { timeout: 120_000 });
}

/** Campos del login embebido de la landing. */
export function camposLogin(page: Page) {
  return {
    correo: page.getByLabel(TEXTOS.etiquetaCorreo, { exact: true }),
    clave: page.getByLabel(TEXTOS.etiquetaClave, { exact: true }),
    ingresar: boton(page, TEXTOS.botonIngresar),
  };
}

/**
 * Login por UI (CU 1.1, §7 pasos 1-2): completa la tarjeta de la landing y
 * espera el 200 de `POST /api/auth/login`. Deja la página en el portal del rol.
 */
export async function iniciarSesion(page: Page, rol: Rol): Promise<void> {
  const { email, password } = entorno().credenciales[rol];
  await esperarSinAvisoServidor(page);
  const { correo, clave, ingresar } = camposLogin(page);
  await correo.fill(email);
  await clave.fill(password);
  const [respuesta] = await Promise.all([
    page.waitForResponse(
      (r) => r.url().includes('/api/auth/login') && r.request().method() === 'POST',
      { timeout: 60_000 },
    ),
    ingresar.click(),
  ]);
  expect(
    respuesta.status(),
    `[runId ${runId}] El login por UI de «${rol}» respondió HTTP ${respuesta.status()} (se esperaba 200).`,
  ).toBe(200);
}

/**
 * Cierra la sesión por UI: botón «Cerrar sesión» de la barra → diálogo →
 * «Cerrar sesión» → vuelve a la landing.
 */
export async function cerrarSesion(page: Page): Promise<void> {
  await boton(page, TEXTOS.cerrarSesion).first().click();
  await expect(texto(page, '¿Desea cerrar la sesión?')).toBeVisible();
  // Con el diálogo abierto, la barrera modal saca de la semántica la barra
  // de abajo: el último botón «Cerrar sesión» es el de confirmar.
  await boton(page, TEXTOS.cerrarSesion).last().click();
  await page.waitForURL(URL_LANDING);
}

/**
 * Navega por la barra del portal. En escritorio las opciones son botones;
 * si la barra quedó compacta, se abre el menú «Abrir navegación».
 */
export async function irPorNavbar(page: Page, opcion: string): Promise<void> {
  const directo = boton(page, opcion);
  if (await directo.first().isVisible()) {
    await directo.first().click();
    return;
  }
  await boton(page, TEXTOS.abrirNavegacion).click();
  await page
    .getByRole('menuitem', { name: opcion, exact: true })
    .or(page.getByRole('menuitemcheckbox', { name: opcion, exact: true }))
    .first()
    .click();
}

/**
 * Adjunta un screenshot al reporte y re-lanza el error con el runId (§11.5).
 * Uso: `await conCaptura(page, testInfo, 'paso', async () => { ... })`.
 */
export async function conCaptura<T>(
  page: Page,
  testInfo: TestInfo,
  paso: string,
  accion: () => Promise<T>,
): Promise<T> {
  try {
    return await accion();
  } catch (error) {
    const ruta = testInfo.outputPath(`fallo-${paso.replace(/[^\w-]+/g, '_')}.png`);
    await page.screenshot({ path: ruta, fullPage: true }).catch(() => undefined);
    await testInfo.attach(`fallo: ${paso}`, { path: ruta, contentType: 'image/png' }).catch(() => undefined);
    const mensaje = error instanceof Error ? error.message : String(error);
    throw new Error(`[runId ${runId}] Falló el paso «${paso}»: ${mensaje}`, { cause: error });
  }
}
