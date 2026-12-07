import { expect, type Locator, type Page } from '@playwright/test';
import { entorno, type Rol } from './e2e_env';

/** Banner global de wake-up (lib/ui/componentes/aviso_conexion_servidor.dart). */
export const AVISO_SERVIDOR = 'Conectando con el servidor';

/** Portal de cada rol tras el login web (lib/routing/ruta_app.dart). */
const PORTAL: Record<Rol, string> = {
  paciente: '/paciente',
  funcionario: '/funcionario',
  medico: '/medico',
};

/** Abre la landing y espera que el app esté listo para interactuar. */
export async function abrirApp(page: Page) {
  await page.goto(`${entorno().e2eBaseUrl}/#/`);
  await page.waitForURL('**/#/');
  await expect(page.getByRole('button', { name: 'Ingresar' })).toBeVisible({ timeout: 60_000 });
  await esperarSinAvisoServidor(page);
}

/** Espera que desaparezca «Conectando con el servidor…» (hasta 2 min de wake-up). */
export async function esperarSinAvisoServidor(page: Page) {
  await expect(page.getByText(AVISO_SERVIDOR)).toHaveCount(0, { timeout: 120_000 });
}

/**
 * Escribe en un campo de texto de Flutter web. El `<input>` real se crea recién
 * al enfocar el nodo de semántica: por eso se toca el campo y se escribe con el
 * teclado (como un usuario), en vez de `fill`.
 */
export async function escribir(page: Page, campo: Locator, texto: string) {
  // El foco llega al <input> un instante después del toque y las primeras teclas
  // pueden perderse: se verifica el valor y se reintenta.
  await expect(async () => {
    await campo.click();
    await expect(campo).toBeFocused();
    await page.keyboard.press('ControlOrMeta+A');
    await page.keyboard.press('Delete');
    await page.keyboard.type(texto, { delay: 10 });
    await expect(campo).toHaveValue(texto, { timeout: 2_000 });
  }).toPass({ timeout: 30_000 });
}

/** Espera la respuesta HTTP del app que cumple el filtro (método + fragmento de URL + status). */
export function esperarRespuesta(page: Page, metodo: string, fragmento: string | RegExp, status?: number) {
  return page.waitForResponse(
    (r) =>
      r.request().method() === metodo &&
      (typeof fragmento === 'string' ? r.url().includes(fragmento) : fragmento.test(r.url())) &&
      (status === undefined || r.status() === status),
    { timeout: 60_000 },
  );
}

/** CU 1.1 por UI: landing → tarjeta de login → portal del rol. */
export async function iniciarSesion(page: Page, rol: Rol) {
  const { email, password } = entorno().cuentas[rol];
  await abrirApp(page);
  await escribir(page, page.getByRole('textbox', { name: 'Correo electrónico' }), email);
  await escribir(page, page.getByRole('textbox', { name: 'Contraseña' }), password);
  const login = esperarRespuesta(page, 'POST', '/api/auth/login', 200);
  await page.getByRole('button', { name: 'Ingresar' }).click();
  await login;
  await page.waitForURL(`**/#${PORTAL[rol]}`);
}

/**
 * RF-02 por UI: menú de la cuenta (avatar + nombre ▾) → «Cerrar sesión» → diálogo
 * «¿Quieres cerrar la sesión?» → botón «Cerrar sesión». El backend revoca el token.
 */
export async function cerrarSesion(page: Page) {
  await page.getByRole('button', { name: /^Abrir menú de la cuenta/ }).click();
  await page.getByRole('button', { name: 'Cerrar sesión', exact: true }).click();
  const dialogo = page.getByRole('alertdialog');
  await expect(dialogo.getByText('¿Quieres cerrar la sesión?')).toBeVisible();
  const logout = esperarRespuesta(page, 'POST', '/api/auth/logout');
  await dialogo.getByRole('button', { name: 'Cerrar sesión' }).click();
  await logout;
  // El cierre vuelve a la raíz pública (con o sin «#/» según cómo recargue el app).
  await page.waitForURL(/:\d+\/(#\/)?$/);
  await expect(page.getByRole('button', { name: 'Ingresar' })).toBeVisible({ timeout: 60_000 });
}

/** Cambio de rol siempre por UI: logout real + login nuevo. */
export async function cambiarARol(page: Page, rol: Rol) {
  await cerrarSesion(page);
  await iniciarSesion(page, rol);
}

/**
 * Navega con la barra del portal y espera la ruta resultante.
 * Funcionario: botón «Abrir navegación» → opción del menú.
 * Paciente y médico: botón directo de la barra superior.
 */
export async function irA(page: Page, item: string, ruta: string) {
  const menu = page.getByRole('button', { name: 'Abrir navegación' });
  if (await menu.isVisible()) {
    await menu.click();
    await page.getByRole('menuitemcheckbox', { name: item, exact: true }).click();
  } else {
    await page.getByRole('button', { name: item, exact: true }).first().click();
  }
  await page.waitForURL(`**/#${ruta}`);
}

/** Nombre accesible con los espacios y saltos de línea normalizados. */
export async function nombreAccesible(locator: Locator): Promise<string> {
  // Primera línea del snapshot accesible: «- <rol> "<nombre>"» (a veces entre comillas simples).
  const primera = (await locator.ariaSnapshot()).split('\n')[0];
  const desde = primera.indexOf('"');
  const hasta = primera.lastIndexOf('"');
  const nombre = desde >= 0 && hasta > desde ? primera.slice(desde + 1, hasta) : '';
  return nombre.replace(/\\"/g, '"').replace(/\s+/g, ' ').trim();
}

// ------------------------------------------------------------------ formularios

/** Etiqueta de la UI para cada `DiaSemana` del backend. */
export const NOMBRE_DIA = {
  LUNES: 'Lunes',
  MARTES: 'Martes',
  MIERCOLES: 'Miércoles',
  JUEVES: 'Jueves',
  VIERNES: 'Viernes',
  SABADO: 'Sábado',
  DOMINGO: 'Domingo',
} as const;

function escaparRegex(texto: string) {
  return texto.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

/**
 * Elige una opción de un `CampoSelector` (DropdownButtonFormField): el botón se
 * llama «<etiqueta> <valor actual>» y el menú expone `menuitem` por opción.
 */
export async function elegirOpcion(page: Page, etiqueta: string, opcion: string | RegExp) {
  await page.getByRole('button', { name: new RegExp(`^${escaparRegex(etiqueta)}\\b`) }).first().click();
  const menu = page.getByRole('menu');
  const item =
    typeof opcion === 'string'
      ? menu.getByRole('menuitem', { name: new RegExp(`(^|\\s)${escaparRegex(opcion)}$`) })
      : menu.getByRole('menuitem', { name: opcion });
  await item.first().click();
  await expect(menu).toHaveCount(0);
}

/**
 * Fija una hora con `SelectorHoraMedia` (lib/ui/componentes/selector_hora_media.dart):
 * AM/PM con sus botones, la hora tocando su marca en la esfera (un único botón
 * accesible «12 1 2 … 11»: la marca se ubica por geometría dentro de ese botón,
 * radio 104 de 256) y los minutos con «00»/«30». El visor «HH : MM» confirma.
 */
export async function elegirHora(page: Page, campo: string, hora: number, minuto: 0 | 30) {
  const hh = String(hora).padStart(2, '0');
  const mm = minuto === 0 ? '00' : '30';
  await page.getByRole('textbox', { name: campo }).click();
  const dialogo = page.getByRole('alertdialog');
  await expect(dialogo).toBeVisible();
  await dialogo.getByRole('button', { name: hora >= 12 ? 'PM' : 'AM', exact: true }).click();

  const esfera = dialogo.getByRole('button', { name: /^12 1 2 3 4 5 6 7 8 9 10 11$/ });
  const caja = await esfera.boundingBox();
  if (!caja) throw new Error('No se encontró la esfera del selector de hora.');
  const escala = caja.width / 256;
  const angulo = (2 * Math.PI * (hora % 12)) / 12;
  const x = caja.x + (128 + 104 * Math.sin(angulo)) * escala;
  const y = caja.y + (128 - 104 * Math.cos(angulo)) * escala;
  // Un click (aunque lleve posición) llega a Flutter como «tap» sin posición
  // (marca siempre el 6). Un arrastre largo con recorrido real entra como
  // gesto pan con posiciones correctas: baja desde el centro de la esfera y
  // recorre hasta la marca elegida en muchos pasos.
  await page.mouse.move(caja.x + caja.width / 2, caja.y + caja.height / 2);
  await page.mouse.down();
  await page.mouse.move(x, y, { steps: 20 });
  await page.mouse.up();
  await expect(dialogo).toContainText(new RegExp(`${hh}\\s*:\\s*\\d{2}`), { timeout: 5_000 });
  await dialogo.getByRole('button', { name: mm, exact: true }).click();
  await expect(dialogo).toContainText(new RegExp(`${hh}\\s*:\\s*${mm}`));
  await dialogo.getByRole('button', { name: 'Aceptar' }).click();
  await expect(page.getByRole('textbox', { name: campo })).toHaveValue(`${hh}:${mm}`);
}

const MESES_TITULO = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
  'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
];

/**
 * Calendario del wizard «Reservar Orden»: lleva la vista al mes de `fechaIso`
 * con «Mes siguiente» / «Mes anterior» (encabezado «<Mes> <año>»).
 */
export async function irAlMesDe(page: Page, fechaIso: string) {
  const [anio, mes] = fechaIso.split('-').map(Number);
  const objetivo = `${MESES_TITULO[mes - 1]} ${anio}`;
  await expect(page.getByText('Horarios disponibles')).toBeVisible();
  for (let i = 0; i < 3; i++) {
    if (await page.getByText(objetivo, { exact: true }).isVisible()) return;
    const encabezado = await page.getByText(new RegExp(`^(${MESES_TITULO.join('|')}) \\d{4}$`)).first().textContent();
    const [nombre, a] = (encabezado ?? '').trim().split(' ');
    const actual = Number(a) * 12 + MESES_TITULO.indexOf(nombre);
    const boton = page.getByRole('button', { name: actual < anio * 12 + mes - 1 ? 'Mes siguiente' : 'Mes anterior' });
    await expect(boton, `el calendario no permite llegar a ${objetivo}`).toBeEnabled();
    await boton.click();
  }
  await expect(page.getByText(objetivo, { exact: true })).toBeVisible();
}

/**
 * Tarjeta de turno en «Suspender turno»: filtra por médico con el buscador y
 * devuelve la imagen accesible de la tarjeta (su nombre lleva todo el texto:
 * «<médico> — <especialidad> <badge> <día> · HH:mm a HH:mm · Consultorio N · …»)
 * y su botón de acción («Suspender turno» o «Habilitar»), que la sigue en el
 * árbol accesible (se aparean por posición en la lista).
 */
export async function tarjetaTurno(page: Page, medico: string, fragmento: string) {
  await escribir(page, page.getByRole('textbox', { name: 'Buscar médico o especialidad' }), medico);
  const tarjetas = page.getByRole('img', { name: new RegExp(`${escaparRegex(medico)} — `) });
  await expect(tarjetas.first()).toBeVisible();
  await expect(page.getByText(/\d+ turnos? de atención/)).toBeVisible();
  const nombres = await tarjetas.evaluateAll((els) => els.map((e) => e.getAttribute('aria-label') ?? ''));
  const indice = nombres.findIndex((n) => n.includes(fragmento));
  if (indice < 0) {
    throw new Error(`No hay tarjeta de turno de «${medico}» con «${fragmento}». Tarjetas: ${nombres.join(' | ')}`);
  }
  const acciones = page.getByRole('button', { name: /^(Suspender turno|Habilitar)$/ });
  await expect(acciones).toHaveCount(nombres.length);
  return { imagen: tarjetas.nth(indice), boton: acciones.nth(indice) };
}
