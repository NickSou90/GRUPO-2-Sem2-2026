import { expect, test, type Locator, type Page } from '@playwright/test';
import {
  ahoraMontevideo,
  anotar,
  buscarTurnoE2E,
  cargarMundo,
  ErrorBackend,
  fechaConDia,
  horaCorta,
  sumarDias,
  type MundoE2E,
} from '../harness/e2e_api';
import { MUNDO, runId } from '../harness/e2e_env';
import { evitarCruzarLaMedianoche } from '../harness/e2e_reloj';
import { abrirApp, elegirOpcion, esperarRespuesta, iniciarSesion, irA, irAlMesDe } from '../harness/e2e_ui';

/**
 * PW1 T1 — CU 1.1 Iniciar sesión (feliz) + CU 2.2 Reservar orden completo +
 * cancelación de teardown (RF-09). Brief PW1 §7.
 * Arrange y asserts de sello por API real; Act siempre por UI real.
 *
 * Diferencias con el brief, verificadas contra el código:
 * - La confirmación se abre con `pushNamed` (go_router 18): la pantalla
 *   «¡Reserva confirmada!» aparece, pero la URL sigue en /paciente/reservar-orden.
 *   No se asserta la URL /paciente/reserva-confirmada.
 * - Una reserva futura cancelada sigue en «Próximas» con el badge «Cancelada»
 *   (las pestañas se cortan por fecha): se verifica el badge, no que la fila desaparezca.
 * - El título del diálogo viaja en el nombre accesible de su grupo
 *   («Cancelar reserva <fecha, HH:mm>»), no como texto suelto.
 *
 * Deuda de accesibilidad (PR aparte, no se parchea el app): la celda del
 * calendario no expone `onTap` en su semántica; se toca con puntero real.
 */

const VENTANA_AGENDA_DIAS = 28; // DIAS_AGENDA_POR_DEFECTO (TurnoService)

let mundo: MundoE2E | undefined;
let reservaPendiente: number | undefined;

test.afterEach(async ({}, testInfo) => {
  // Red de seguridad: si el test cayó después de reservar, se cancela por API
  // para no dejar el cupo tomado (la próxima corrida igual se autolimpia).
  if (mundo && reservaPendiente !== undefined) {
    const id = reservaPendiente;
    await mundo.paciente.cancelarReserva(id).then(
      () => anotar(`T1 teardown: reserva #${id} cancelada por API.`),
      (e: unknown) => anotar(`T1 teardown: no se pudo cancelar la reserva #${id}: ${String(e)}`),
    );
  }
  if (testInfo.status !== testInfo.expectedStatus) {
    console.error(`[runId ${runId}] Falló «${testInfo.title}». Screenshot y trace en ${testInfo.outputDir}`);
  }
});

test('[PW1] [e2e] T1 — el paciente inicia sesión, reserva y cancela (CU 1.1 · CU 2.2 · RF-09)', async ({
  page,
}, testInfo) => {
  testInfo.annotations.push({ type: 'runId', description: runId });

  // ---------------------------------------------------------------- arrange (API, §7.1)
  await evitarCruzarLaMedianoche(testInfo, 3); // «hoy» se fija acá y define la agenda
  mundo = await cargarMundo();
  const m = mundo;
  const hoy = ahoraMontevideo();
  const { diaSemana, horaInicio } = MUNDO.turnoViernes;

  // §7.1.2 — turno E2E por su identidad completa (médico + VIERNES + 09:00).
  // PW2 T2 lo suspende y lo vuelve a habilitar en su teardown; si una corrida
  // cortada lo dejó suspendido, se habilita por API (self-healing).
  const turno = await buscarTurnoE2E(m, diaSemana, horaInicio, ['HABILITADO', 'SUSPENDIDO_TEMPORAL', 'SUSPENDIDO_PERMANENTE']);
  if (!turno) {
    throw new Error(
      `[runId ${runId}] No existe el turno E2E VIERNES 09:00–12:00 del médico E2E (#${m.medicoId}): ` +
        'corré «npm run provisionar» (docs/briefs/e2e-cuentas.md).',
    );
  }
  if (turno.estado !== 'HABILITADO') {
    await m.funcionario.habilitarTurno(turno.id);
    anotar(`T1 (self-healing): el turno #${turno.id} estaba ${turno.estado}; se habilitó por API.`);
  }

  // §7.1.5 — limpieza inicial: reservas vivas del paciente en el turno E2E que
  // dejó una corrida anterior (de PW1 o de PW2). Se cancelan antes de leer la
  // agenda para que sus cupos vuelvan a estar libres.
  for (const r of await m.paciente.misReservas()) {
    if (r.turnoId !== turno.id || r.estado !== 'RESERVADO' || r.fecha < hoy.fecha) continue;
    try {
      await m.paciente.cancelarReserva(r.id);
      anotar(`T1 limpieza inicial: reserva #${r.id} (${r.fecha} ${r.hora ?? ''}) cancelada por API.`);
    } catch (e) {
      // 409 = faltan menos de 48 h (RN-05): no se puede cancelar y no molesta,
      // porque T1 reserva el último día de la agenda.
      if (!(e instanceof ErrorBackend && e.status === 409)) throw e;
      anotar(`T1 limpieza inicial: la reserva #${r.id} (${r.fecha}) no se puede cancelar: ${e.detail}`);
    }
  }

  // §7.1.3-4 — último día con cupo de la ventana y su última hora libre.
  const hasta = sumarDias(hoy.fecha, VENTANA_AGENDA_DIAS - 1);
  const [agenda] = await m.paciente.agenda(turno.id, hoy.fecha, hasta);
  const dias = (agenda?.dias ?? []).filter((d) => d.horasDisponibles.length > 0 && d.fecha > hoy.fecha);
  if (dias.length === 0) {
    throw new Error(
      `[runId ${runId}] El turno E2E #${turno.id} no tiene horas disponibles entre ${hoy.fecha} y ${hasta} ` +
        '(cupo agotado en toda la ventana).',
    );
  }
  const dia = dias[dias.length - 1];
  const fecha = dia.fecha;
  const hora = horaCorta([...dia.horasDisponibles].sort().at(-1)!);
  const fechaHora = `${fechaConDia(fecha)}, ${hora}`;
  testInfo.annotations.push({ type: 'elección', description: `turno #${turno.id}, ${fecha} ${hora} («${fechaHora}»)` });

  // ---------------------------------------------------------------- 1. acceso
  await test.step('① landing con la tarjeta de login', async () => {
    await abrirApp(page);
    await expect(page.getByText('Gestión médica inteligente y conectada', { exact: true }).first()).toBeVisible();
    await expect(page.getByText('Iniciar sesión', { exact: true }).first()).toBeVisible();
  });

  // ---------------------------------------------------------------- 2. login por UI (CU 1.1)
  await test.step('② login por UI del paciente (CU 1.1)', async () => {
    await iniciarSesion(page, 'paciente');
    await expect(page).toHaveURL(/#\/paciente$/);
    await expect(page.getByText('Inicio de paciente').first()).toBeVisible();
  });

  // ---------------------------------------------------------------- 3-4. wizard: especialidad
  await test.step('③④ «Reservar orden» y especialidad E2E', async () => {
    await irA(page, 'Reservar orden', '/paciente/reservar-orden');
    await expect(page.getByText('Reservar orden', { exact: true }).first()).toBeVisible();
    await expect(page.getByText('Selecciona tu consulta médica', { exact: true })).toBeVisible();
    // La opción se elige por nombre exacto al final: si trajera « · requiere pase»
    // no matchea, y el aviso de abajo delata la especialidad mal provista.
    await elegirOpcion(page, 'Especialidad', MUNDO.especialidad);
    await expect(
      page.getByText('Esta especialidad no requiere pase.'),
      `«${MUNDO.especialidad}» debe estar provista con requiere_pase = false.`,
    ).toBeVisible();
  });

  // ---------------------------------------------------------------- 5. médico
  await test.step('⑤ tarjeta del médico E2E', async () => {
    const tarjeta = page.getByRole('button', { name: new RegExp(`^${MUNDO.medico.nombre} `) });
    await expect(tarjeta, `No aparece la tarjeta del médico «${MUNDO.medico.nombre}».`).toBeVisible();
    await expect(tarjeta).toHaveAccessibleName(/Próximo disponible: |\d+ horarios? libres?/);
    await tarjeta.click();
  });

  // ---------------------------------------------------------------- 6. calendario
  await test.step('⑥ calendario: mes y día elegidos en el arrange', async () => {
    await expect(page.getByText('Horarios disponibles').first()).toBeVisible();
    await expect(page.getByText('Elige un día en verde para ver sus horarios.', { exact: true })).toBeVisible();
    await irAlMesDe(page, fecha);
    const celda = page.getByRole('button', { name: new RegExp(`^${Number(fecha.slice(8, 10))}, \\d+ horarios?$`) });
    await expect(celda, `El día ${fecha} ya no está disponible en el calendario.`).toBeVisible();
    // DEUDA a11y (PR aparte): la celda es `Semantics(excludeSemantics: true)` sin
    // `onTap`, así que el «tap» de accesibilidad no llega al InkWell. Se toca con un
    // gesto de puntero real, como un usuario con mouse (mismo recurso que `elegirHora`).
    const panelDia = page.getByText(new RegExp(`^${fechaConDia(fecha)} · \\d+ horarios?$`));
    await expect(async () => {
      if (!(await panelDia.isVisible())) await tocarConPuntero(page, celda);
      await expect(panelDia).toBeVisible({ timeout: 5_000 });
    }, `Tocar el día ${fecha} no abrió sus horarios.`).toPass({ timeout: 30_000 });
    await expect(page.getByRole('button', { name: hora, exact: true })).toBeVisible();
  });

  // ---------------------------------------------------------------- 7. hora
  await test.step('⑦ hora y resumen «Fecha y horario elegidos»', async () => {
    await expect(async () => {
      await page.getByRole('button', { name: hora, exact: true }).click();
      await expect(page.getByText('Fecha y horario elegidos')).toBeVisible({ timeout: 3_000 });
    }, `Tocar la hora ${hora} no mostró el resumen.`).toPass({ timeout: 30_000 });
    await expect(page.getByText(fechaHora).first(), `El resumen no muestra «${fechaHora}».`).toBeVisible();
  });

  // ---------------------------------------------------------------- 8. confirmar (cierre CU 2.2)
  let reservaId = 0;
  await test.step('⑧ «Confirmar reserva» → «¡Reserva confirmada!»', async () => {
    const reservar = esperarRespuesta(page, 'POST', /\/api\/reservas$/);
    await page.getByRole('button', { name: 'Confirmar reserva' }).click();
    const resp = await reservar;
    if (resp.status() !== 201) {
      throw new Error(`[runId ${runId}] POST /api/reservas respondió HTTP ${resp.status()}: ${await resp.text()}`);
    }
    reservaId = ((await resp.json()) as { id: number }).id;
    reservaPendiente = reservaId;
    testInfo.annotations.push({ type: 'reserva', description: `#${reservaId}` });

    await expect(page.getByText('¡Reserva confirmada!', { exact: true })).toBeVisible();
    await expect(page.getByText('Tu consulta médica fue agendada correctamente.', { exact: true })).toBeVisible();
    await expect(page.getByText('Detalles de la reserva', { exact: true })).toBeVisible();
    for (const [etiqueta, valor] of [
      ['Especialidad', MUNDO.especialidad],
      ['Médico', MUNDO.medico.nombre],
      ['Día y hora', fechaHora],
      ['Estado', 'Confirmada'],
    ] as const) {
      await expect(page.getByText(etiqueta, { exact: true }).first(), `Falta el campo «${etiqueta}».`).toBeVisible();
      await expect(page.getByText(valor, { exact: true }).first(), `«${etiqueta}» no muestra «${valor}».`).toBeVisible();
    }
    await expect(page.getByText(`Código: ${reservaId}`, { exact: true })).toBeVisible();
  });

  // ---------------------------------------------------------------- 9. listado (RF-10 de paso)
  await test.step('⑨ la reserva aparece en «Reservas próximas» como Confirmada', async () => {
    await irA(page, 'Reservas', '/paciente/reservas-vigentes');
    await expect(page.getByText('Próximas', { exact: true }).first()).toBeVisible();
    await expect(page.getByText('Reservas próximas')).toBeVisible();
    await expect(page.getByText(/^\d+ reservas?$/)).toBeVisible();
    await expect(page.getByText(`MS-${reservaId}`, { exact: true })).toBeVisible();
    const fila = await filaDeReserva(page, reservaId);
    expect(fila.encabezado, `encabezado de la fila MS-${reservaId}`).toBe(fechaHora);
    expect(fila.estado, `badge de la fila MS-${reservaId}`).toBe('Confirmada');
  });

  // ---------------------------------------------------------------- 10. sello por API
  await test.step('⑩ por API: la reserva está RESERVADO con fecha, hora y médico', async () => {
    const reserva = await m.paciente.reserva(reservaId);
    expect(reserva.estado, 'estado en el backend').toBe('RESERVADO');
    expect(reserva.fecha, 'fecha en el backend').toBe(fecha);
    expect(horaCorta(reserva.hora ?? ''), 'hora en el backend').toBe(hora);
    expect(reserva.medico?.id, 'médico en el backend').toBe(m.medicoId);
    expect(reserva.pase, 'la especialidad E2E no requiere pase').toBeNull();
  });

  // ---------------------------------------------------------------- 11. cancelar (RF-09)
  await test.step('⑪ cancelación por UI (teardown, RF-09)', async () => {
    await (await botonCancelarDe(page, reservaId)).click();
    const dialogo = page.getByRole('alertdialog').or(page.getByRole('dialog')).first();
    // El título viaja en el nombre accesible del grupo: «Cancelar reserva <fecha, HH:mm>».
    await expect(dialogo.getByRole('group', { name: `Cancelar reserva ${fechaHora}` })).toBeVisible();
    await expect(dialogo.getByRole('button', { name: 'Volver' })).toBeVisible();
    const cancelar = esperarRespuesta(page, 'DELETE', `/api/reservas/${reservaId}`);
    await dialogo.getByRole('button', { name: 'Confirmar cancelación' }).click();
    expect((await cancelar).status(), `DELETE /api/reservas/${reservaId} debía responder 204.`).toBe(204);
    reservaPendiente = undefined;
    await expect(page.getByText('La reserva fue cancelada.')).toBeVisible();
    // Diferencia con el brief (manda el código, reservas_view_model.dart): las
    // pestañas se cortan por FECHA, así que una reserva futura cancelada sigue en
    // «Próximas» con el badge «Cancelada». Se verifica el badge de ESTA fila.
    await expect
      .poll(async () => (await filaDeReserva(page, reservaId)).estado, {
        message: `La fila MS-${reservaId} debía pasar a «Cancelada».`,
      })
      .toBe('Cancelada');
  });

  // ---------------------------------------------------------------- 12. estado final por API
  await test.step('⑫ por API: la reserva quedó CANCELADO', async () => {
    expect((await m.paciente.reserva(reservaId)).estado).toBe('CANCELADO');
  });
});

// ------------------------------------------------------------------ helpers del spec

/**
 * Toque con puntero real sobre el centro del elemento. Un `click()` sobre un nodo
 * de semántica llega a Flutter como acción de accesibilidad; un arrastre corto
 * entra como gesto de puntero y lo atiende el InkWell aunque el nodo no exponga `onTap`.
 */
async function tocarConPuntero(page: Page, elemento: Locator) {
  await elemento.scrollIntoViewIfNeeded();
  const caja = await elemento.boundingBox();
  if (!caja) throw new Error(`[runId ${runId}] El elemento a tocar no tiene posición en pantalla.`);
  const x = caja.x + caja.width / 2;
  const y = caja.y + caja.height / 2;
  await page.mouse.move(x, y);
  await page.mouse.down();
  await page.mouse.move(x + 1, y + 1, { steps: 2 });
  await page.mouse.move(x, y, { steps: 2 });
  await page.mouse.up();
}

/**
 * Encabezado y badge de la fila de una reserva en «Reservas». Cada fila se lee
 * como «<Día d de mes de aaaa>, HH:mm <Estado> MÉDICO … CÓDIGO … MS-<id>»; se
 * toma el encabezado que precede al código de ESTA reserva (puede haber filas
 * de corridas anteriores con la misma fecha y hora).
 */
async function filaDeReserva(page: Page, id: number) {
  const listado = (await page.locator('body').ariaSnapshot()).replace(/\s+/g, ' ');
  const hastaCodigo = listado.slice(0, listado.indexOf(`MS-${id}`));
  const filas = [...hastaCodigo.matchAll(/(\p{L}+ \d{1,2} de \p{L}+ de \d{4}, \d{2}:\d{2}) (\p{L}+) MÉDICO/gu)];
  const fila = filas.at(-1);
  return { encabezado: fila?.[1], estado: fila?.[2] };
}

/**
 * Botón «Cancelar» de la fila MS-<id>. Cada tarjeta web lleva su botón
 * (BotonCancelarReserva) al pie, en el mismo orden que los códigos: se aparean
 * por posición, igual que `tarjetaTurno` en el harness.
 */
async function botonCancelarDe(page: Page, id: number) {
  const listado = await page.locator('body').ariaSnapshot();
  // Un mismo código puede aparecer más de una vez en el snapshot (texto + nombre).
  const codigos = [...new Set([...listado.matchAll(/MS-(\d+)/g)].map((c) => Number(c[1])))];
  const indice = codigos.indexOf(id);
  if (indice < 0) throw new Error(`[runId ${runId}] No se encontró la fila MS-${id} en «Reservas».`);
  const botones = page.getByRole('button', { name: 'Cancelar', exact: true });
  await expect(botones, 'Cada fila de «Reservas próximas» debe tener su botón «Cancelar».').toHaveCount(codigos.length);
  return botones.nth(indice);
}
