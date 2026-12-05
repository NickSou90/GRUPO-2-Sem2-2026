import { expect, test, type Page } from '@playwright/test';
import {
  ahoraMontevideo,
  anotar,
  buscarTurnoE2E,
  cargarMundo,
  diaSemanaDe,
  ErrorBackend,
  fechaConDia,
  fechaLarga,
  horaCorta,
  sumarDias,
  type MundoE2E,
} from '../harness/e2e_api';
import { MUNDO, runId } from '../harness/e2e_env';
import { aMinutos, evitarCruzarLaMedianoche, hhmm } from '../harness/e2e_reloj';
import {
  cambiarARol,
  elegirOpcion,
  esperarRespuesta,
  iniciarSesion,
  irA,
  irAlMesDe,
  nombreAccesible,
  tarjetaTurno,
} from '../harness/e2e_ui';

/**
 * PW2 T2 — CU 3.4.2 Suspender turno (RF-21, CRÍTICO) + RF-22 Habilitar + RN-11.
 * Suspensión sin y con reservas, habilitación por UI y la reserva confirmada del
 * paciente intacta tras la suspensión (RN-11: entra en vigor después de la última
 * consulta reservada).
 */

/** Duración máxima del spec, para no cruzar la medianoche a mitad de camino. */
const DURACION_MAX_MIN = 6;

/** Horas que ofrece el turno VIERNES del mundo (09:00–11:30). */
const HORAS_TURNO_VIERNES: string[] = [];
for (let h = aMinutos(MUNDO.turnoViernes.horaInicio); h < aMinutos(MUNDO.turnoViernes.horaFin); h += 30) {
  HORAS_TURNO_VIERNES.push(hhmm(h));
}

let mundo: MundoE2E | undefined;
let turnoId: number | undefined;
let reservaDelTest: number | undefined;

// Teardown garantizado (brief §8.1.3): pase lo que pase, el turno VIERNES vuelve a
// HABILITADO. La reserva del paso ⑤ (a semanas de distancia: cancelable, RN-05)
// también se cancela, para que la próxima corrida arranque sin reservas.
test.afterEach(async () => {
  if (!mundo || !turnoId) return;
  if (reservaDelTest !== undefined) {
    const id = reservaDelTest;
    await mundo.paciente.cancelarReserva(id).then(
      () => anotar(`T2 teardown: reserva #${id} cancelada por API.`),
      (e: unknown) => anotar(`T2 teardown: no se pudo cancelar la reserva #${id}: ${String(e)}`),
    );
    reservaDelTest = undefined;
  }
  const habilitado = (await mundo.funcionario.turnosPorEstado('HABILITADO')).some((t) => t.id === turnoId);
  if (!habilitado) {
    await mundo.funcionario.habilitarTurno(turnoId);
    anotar(`T2 teardown: turno #${turnoId} habilitado por API.`);
  }
});

test('[PW2] [e2e] T2 — ciclo de suspensión entre roles con RN-11 (CU 3.4.2 · RF-22)', async ({ page }, testInfo) => {
  // ---------------------------------------------------------------- arrange (API)
  await evitarCruzarLaMedianoche(testInfo, DURACION_MAX_MIN);
  mundo = await cargarMundo();
  const m = mundo;
  const hoy = ahoraMontevideo();
  const { diaSemana, horaInicio } = MUNDO.turnoViernes;

  const turno = await buscarTurnoE2E(m, diaSemana, horaInicio, ['HABILITADO', 'SUSPENDIDO_TEMPORAL', 'SUSPENDIDO_PERMANENTE']);
  if (!turno) {
    throw new Error(
      `[runId ${runId}] No existe el turno E2E VIERNES 09:00–12:00 del médico E2E: corré «npm run provisionar».`,
    );
  }
  turnoId = turno.id;
  if (turno.estado !== 'HABILITADO') {
    await m.funcionario.habilitarTurno(turno.id);
    anotar(`T2 (self-healing): el turno #${turno.id} estaba ${turno.estado}; se habilitó por API.`);
  }

  // Limpieza inicial: reservas vivas del paciente en el turno (corridas cortadas de
  // PW1 o de T2). El paso ② necesita el turno sin reservas pendientes.
  for (const r of await m.paciente.misReservas()) {
    if (r.turnoId !== turno.id || r.estado !== 'RESERVADO' || r.fecha < hoy.fecha) continue;
    try {
      await m.paciente.cancelarReserva(r.id);
      anotar(`T2 limpieza inicial: reserva #${r.id} (${r.fecha}) cancelada por API.`);
    } catch (e) {
      if (!(e instanceof ErrorBackend && e.status === 409)) throw e;
      // RN-05: faltan menos de 48 h. Solo pasa si una corrida cortada dejó la reserva
      // y nadie corrió los E2E durante semanas.
      throw new Error(
        `[runId ${runId}] La reserva #${r.id} del turno VIERNES (${r.fecha}) quedó de una corrida cortada y ` +
          `ya no se puede cancelar (faltan menos de 48 h). T2 necesita el turno sin reservas: ` +
          `vuelve a correrlo después del ${r.fecha}.`,
      );
    }
  }

  // ¿El médico tiene otros turnos habilitados de la misma especialidad? (p. ej. el
  // «turno del día» de T1). Si los tiene, su tarjeta sigue en el catálogo aunque el
  // turno VIERNES esté suspendido: lo que tiene que desaparecer son sus horarios.
  const otrosTurnos = (await m.funcionario.turnosPorEstado('HABILITADO')).filter(
    (t) => t.medicoId === m.medicoId && t.id !== turno.id && t.especialidadId === m.especialidadId,
  );
  // Primer viernes estrictamente posterior a hoy: siempre dentro de la agenda de 28 días.
  let viernes = sumarDias(hoy.fecha, 1);
  while (diaSemanaDe(viernes) !== 'VIERNES') viernes = sumarDias(viernes, 1);
  const diaViernes = Number(viernes.slice(8, 10));

  // ---------------------------------------------------------------- 1. línea base (paciente)
  await iniciarSesion(page, 'paciente');
  await test.step('① el turno VIERNES está en el catálogo del paciente', async () => {
    const tarjeta = await abrirCatalogo(page);
    await expect(tarjeta).toBeVisible();
    await tarjeta.click();
    await irAlMesDe(page, viernes);
    await expect(page.getByRole('button', { name: new RegExp(`^${diaViernes}, \\d+ horarios?$`) })).toBeVisible();
  });

  // ---------------------------------------------------------------- 2. suspensión sin reservas
  await cambiarARol(page, 'funcionario');
  await test.step('② suspensión temporal SIN reservas: vigencia inmediata', async () => {
    await irA(page, 'Suspender turno', '/funcionario/suspender-turno');
    await expect(page.getByText('Suspender turno', { exact: true }).first()).toBeVisible();
    const { imagen, boton } = await tarjetaTurno(page, MUNDO.medico.nombre, 'Viernes · 09:00 a 12:00');
    expect(await nombreAccesible(imagen)).toContain(`${MUNDO.medico.nombre} — ${MUNDO.especialidad} Disponible`);
    await boton.click();

    const dialogo = await revisarSuspension(page, turno.id);
    expect(await nombreAccesible(dialogo)).toContain(
      `Entrará en vigor el ${fechaLarga(hoy.fecha)}. ` +
        'No hay reservas confirmadas pendientes. La suspensión se aplica de forma inmediata.',
    );
    await confirmarSuspension(page, turno.id, hoy.fecha);
    await expect(imagen).toHaveAccessibleName(/Suspendido temporalmente/);
    const suspendidos = await m.funcionario.turnosPorEstado('SUSPENDIDO_TEMPORAL');
    expect(suspendidos.map((t) => t.id)).toContain(turno.id);
  });

  // ---------------------------------------------------------------- 3. el paciente ya no lo ve
  await cambiarARol(page, 'paciente');
  await test.step('③ el turno suspendido no se ofrece al paciente', async () => {
    await afirmarViernesFueraDelCatalogo(page, otrosTurnos.length, viernes, diaViernes);
  });

  // ---------------------------------------------------------------- 4. habilitación por UI (RF-22)
  await cambiarARol(page, 'funcionario');
  await test.step('④ habilitación por UI (RF-22)', async () => {
    await irA(page, 'Habilitar turno', '/funcionario/habilitar-turno');
    await expect(page.getByText('No hay turnos suspendidos temporalmente.')).toHaveCount(0);
    const tarjeta = page.getByRole('button', { name: new RegExp(`^Turno #${turno.id} `) });
    await expect(tarjeta).toBeVisible();
    const habilitacion = esperarRespuesta(page, 'POST', `/api/turnos/${turno.id}/habilitacion`);
    await tarjeta.getByRole('button', { name: 'Habilitar turno', exact: true }).click();
    expect((await habilitacion).status()).toBe(200);
    await expect(page.getByText(`El turno #${turno.id} quedó habilitado.`)).toBeVisible();
    const habilitados = await m.funcionario.turnosHabilitados();
    expect(habilitados.map((t) => t.id)).toContain(turno.id);
  });

  // ---------------------------------------------------------------- 5. el paciente reserva por UI
  await cambiarARol(page, 'paciente');
  let reservaId = 0;
  let fechaReserva = '';
  let horaReserva = '';
  await test.step('⑤ el paciente reserva por UI (último día y última hora libres)', async () => {
    const [agenda] = await m.paciente.agenda(turno.id, hoy.fecha, sumarDias(hoy.fecha, 27));
    const dias = (agenda?.dias ?? []).filter((d) => d.horasDisponibles.length > 0 && d.fecha > hoy.fecha);
    if (dias.length === 0) throw new Error(`[runId ${runId}] El turno #${turno.id} no tiene cupos en 28 días.`);
    const dia = dias[dias.length - 1];
    fechaReserva = dia.fecha;
    horaReserva = horaCorta(dia.horasDisponibles[dia.horasDisponibles.length - 1]);

    const tarjeta = await abrirCatalogo(page);
    await expect(tarjeta).toBeVisible();
    await tarjeta.click();
    await irAlMesDe(page, fechaReserva);
    await page.getByRole('button', { name: new RegExp(`^${Number(fechaReserva.slice(8, 10))}, \\d+ horarios?$`) }).click();
    await page.getByRole('button', { name: horaReserva, exact: true }).click();
    await expect(page.getByText(`${fechaConDia(fechaReserva)}, ${horaReserva}`).first()).toBeVisible();

    const reservar = esperarRespuesta(page, 'POST', /\/api\/reservas$/);
    await page.getByRole('button', { name: 'Confirmar reserva' }).click();
    const resp = await reservar;
    expect(resp.status(), `[runId ${runId}] POST /api/reservas debía responder 201`).toBe(201);
    reservaId = ((await resp.json()) as { id: number }).id;
    reservaDelTest = reservaId;
    // La confirmación se muestra en la misma ruta del wizard (el código actual no
    // navega a /paciente/reserva-confirmada).
    await expect(page.getByText('¡Reserva confirmada!')).toBeVisible();
    await expect(page.getByText(`Código: ${reservaId}`)).toBeVisible();
    await expect(page.getByText(`${fechaConDia(fechaReserva)}, ${horaReserva}`).first()).toBeVisible();
    await expect(page.getByText('Confirmada', { exact: true }).first()).toBeVisible();
    anotar(`T2: reserva #${reservaId} del ${fechaReserva} ${horaReserva} (el teardown la cancela).`);
  });

  // ---------------------------------------------------------------- 6. suspensión con reserva (RN-11)
  await cambiarARol(page, 'funcionario');
  await test.step('⑥ suspensión CON reserva: entra en vigor después de la última consulta (RN-11)', async () => {
    await irA(page, 'Suspender turno', '/funcionario/suspender-turno');
    const { boton } = await tarjetaTurno(page, MUNDO.medico.nombre, 'Viernes · 09:00 a 12:00');
    await boton.click();
    const dialogo = await revisarSuspension(page, turno.id);
    const textoDialogo = await nombreAccesible(dialogo);
    const vigor = /Entrará en vigor el (\d{1,2} de \p{L}+ de \d{4})\./u.exec(textoDialogo)?.[1];
    expect(vigor, 'el preview debe informar la fecha de entrada en vigor').toBeDefined();
    const preview = await m.funcionario.previsualizarSuspension(turno.id);
    expect(vigor).toBe(fechaLarga(preview.fechaEntradaEnVigor));
    expect(preview.fechaEntradaEnVigor > fechaReserva, 'la vigencia debe ser posterior a la última reserva').toBe(true);
    expect(preview.fechaEntradaEnVigor > hoy.fecha).toBe(true);
    expect(textoDialogo).toContain(
      'Se mantiene 1 reserva confirmada. La suspensión comienza después de la última consulta reservada.',
    );
    // Fila de la reserva: «<número> · <paciente> · <cédula> · <estado>» (el código
    // muestra el estado como «Reservado»).
    const { numeroEnTurno } = await m.paciente.reserva(reservaId);
    expect(textoDialogo).toContain(`${numeroEnTurno} · ${MUNDO.paciente.nombre} · ${MUNDO.paciente.ci} · Reservado`);
    await confirmarSuspension(page, turno.id, preview.fechaEntradaEnVigor);
    const suspendidos = await m.funcionario.turnosPorEstado('SUSPENDIDO_TEMPORAL');
    expect(suspendidos.map((t) => t.id)).toContain(turno.id);
  });

  // ---------------------------------------------------------------- 7. la reserva sigue (RN-11 cerrado)
  await cambiarARol(page, 'paciente');
  await test.step('⑦ la reserva confirmada sigue en «Reservas» y el turno no se ofrece', async () => {
    await irA(page, 'Reservas', '/paciente/reservas-vigentes');
    await expect(page.getByText(`MS-${reservaId}`, { exact: true })).toBeVisible();
    // Cada fila es «<Día d de mes de aaaa>, HH:mm <Estado> MÉDICO … CÓDIGO … MS-<id>»;
    // las canceladas de corridas anteriores comparten fecha/hora, así que se toma el
    // encabezado que precede al código de ESTA reserva.
    const listado = (await page.locator('body').ariaSnapshot()).replace(/\s+/g, ' ');
    const hastaCodigo = listado.slice(0, listado.indexOf(`MS-${reservaId}`));
    const filas = [...hastaCodigo.matchAll(/(\p{L}+ \d{1,2} de \p{L}+ de \d{4}, \d{2}:\d{2}) (\p{L}+) MÉDICO/gu)];
    const fila = filas[filas.length - 1];
    expect(fila?.[1], `encabezado de la fila MS-${reservaId}`).toBe(`${fechaConDia(fechaReserva)}, ${horaReserva}`);
    expect(fila?.[2], `estado de la fila MS-${reservaId}`).toBe('Confirmada');
    const detalle = await m.paciente.reserva(reservaId);
    expect(detalle.estado).toBe('RESERVADO');
    await afirmarViernesFueraDelCatalogo(page, otrosTurnos.length, viernes, diaViernes);
  });
});

// ------------------------------------------------------------------ helpers del spec

/** «Reservar orden» → «E2E Medicina General»; devuelve la tarjeta del médico E2E. */
async function abrirCatalogo(page: Page) {
  await irA(page, 'Reservar orden', '/paciente/reservar-orden');
  await elegirOpcion(page, 'Especialidad', MUNDO.especialidad);
  await expect(page.getByText('Esta especialidad no requiere pase.')).toBeVisible();
  return page.getByRole('button', { name: new RegExp(`^${MUNDO.medico.nombre} `) });
}

/**
 * Assert ②: el catálogo del paciente ya no ofrece el turno VIERNES suspendido.
 * - Sin otros turnos habilitados del médico: su tarjeta desaparece.
 * - Con otros (p. ej. el turno del día de T1, que cae un viernes si T1 corrió un
 *   viernes): la tarjeta sigue, y el próximo viernes no tiene ninguno de los
 *   horarios del turno VIERNES (09:00–11:30), tenga o no horarios de otros turnos.
 */
async function afirmarViernesFueraDelCatalogo(page: Page, otrosTurnos: number, viernes: string, dia: number) {
  const tarjeta = await abrirCatalogo(page);
  if (otrosTurnos === 0) {
    await expect(tarjeta).toHaveCount(0);
    return;
  }
  await expect(tarjeta).toBeVisible();
  await tarjeta.click();
  await irAlMesDe(page, viernes);
  const conHorarios = page.getByRole('button', { name: new RegExp(`^${dia}, \\d+ horarios?$`) });
  const sinHorarios = page.getByText(new RegExp(`^${dia}, sin `));
  await expect(conHorarios.or(sinHorarios).first()).toBeVisible();
  if ((await conHorarios.count()) === 0) return; // «sin turno» / «sin cupos»: nada que ofrecer

  // El viernes tiene horarios de OTRO turno: se abren y ninguno es del turno VIERNES.
  const panel = page.getByText(new RegExp(`^${fechaConDia(viernes)} · \\d+ horarios?$`));
  await expect(async () => {
    if (!(await panel.isVisible())) await conHorarios.click();
    await expect(panel).toBeVisible({ timeout: 5_000 });
  }, `Tocar el viernes ${viernes} no abrió sus horarios.`).toPass({ timeout: 30_000 });
  for (const hora of HORAS_TURNO_VIERNES) {
    await expect(page.getByRole('button', { name: hora, exact: true }), `el ${viernes} no debía ofrecer las ${hora}`).toHaveCount(0);
  }
}

/** Diálogo de suspensión: radio «Temporal» (default) → «Revisar suspensión». */
async function revisarSuspension(page: Page, turnoId: number) {
  // El contenido se expone como `group` o, con filas de reservas (avatar), como `img`;
  // su texto viaja en el nombre accesible.
  const modal = page.getByRole('dialog');
  const nombre = /^Suspender turno /;
  const dialogo = modal.getByRole('group', { name: nombre }).or(modal.getByRole('img', { name: nombre }));
  await expect(dialogo).toHaveAccessibleName(
    new RegExp(`${MUNDO.medico.nombre} · ${MUNDO.especialidad} · Viernes, 09:00 a 12:00 · Consultorio 901 Tipo de suspensión`),
  );
  await expect(page.getByRole('radio', { name: 'Temporal' })).toBeChecked();
  const preview = esperarRespuesta(page, 'POST', `/api/turnos/${turnoId}/suspension/previsualizar`);
  await page.getByRole('button', { name: 'Revisar suspensión' }).click();
  expect((await preview).status()).toBe(200);
  await expect(dialogo).toHaveAccessibleName(/Entrará en vigor el /);
  return dialogo;
}

/** «Confirmar suspensión» → banner global con la fecha de vigencia. */
async function confirmarSuspension(page: Page, turnoId: number, fechaVigor: string) {
  const confirmar = esperarRespuesta(page, 'POST', `/api/turnos/${turnoId}/suspension/confirmar`);
  await page.getByRole('button', { name: 'Confirmar suspensión' }).click();
  expect((await confirmar).status()).toBe(200);
  await expect(
    page.getByText(`Suspensión confirmada desde el ${fechaLarga(fechaVigor)}. Las reservas confirmadas se mantienen.`),
  ).toBeVisible();
}
