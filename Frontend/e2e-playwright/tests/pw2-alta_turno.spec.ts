import { expect, test } from '@playwright/test';
import {
  ahoraMontevideo,
  anotar,
  buscarTurnoE2E,
  cargarMundo,
  type TurnoDTO,
} from '../harness/e2e_api';
import { MUNDO, runId } from '../harness/e2e_env';
import { evitarCruzarLaMedianoche } from '../harness/e2e_reloj';
import {
  elegirOpcion,
  elegirHora,
  esperarRespuesta,
  iniciarSesion,
  irA,
  NOMBRE_DIA,
  tarjetaTurno,
} from '../harness/e2e_ui';

/**
 * PW2 T1 — CU 3.4.1 Alta de turno (RF-20, CRÍTICO).
 * La funcionaria E2E crea por UI el «turno del día» (día de hoy, 14:00–20:30), que
 * T3 usa cuando tiene una hora a tiempo. Idempotente: si ya existe, solo verifica
 * que aparece en el listado. Corre cualquier día y a cualquier hora (la franja no
 * depende de la hora actual; solo se evita cruzar la medianoche).
 */
test('[PW2] [e2e] T1 — alta del turno del día por UI (CU 3.4.1)', async ({ page }, testInfo) => {
  // ---------------------------------------------------------------- arrange (API)
  await evitarCruzarLaMedianoche(testInfo, 3);
  const mundo = await cargarMundo();
  const hoy = ahoraMontevideo();
  const { horaInicio, horaFin } = MUNDO.turnoDelDia;
  let previo = await buscarTurnoE2E(mundo, hoy.diaSemana, horaInicio, [
    'HABILITADO',
    'SUSPENDIDO_TEMPORAL',
    'SUSPENDIDO_PERMANENTE',
  ]);
  if (previo && previo.estado !== 'HABILITADO') {
    // Self-healing: un turno suspendido igual ocupa la franja (el alta daría 409).
    previo = await mundo.funcionario.habilitarTurno(previo.id);
    anotar(`T1 (self-healing): el turno del día #${previo.id} estaba suspendido; se habilitó por API.`);
  }
  const crear = !previo;
  anotar(
    crear
      ? `T1: no existe turno del día ${hoy.diaSemana} ${horaInicio}; se crea por UI.`
      : `T1: el turno del día ya existe (#${previo!.id}); solo se verifica el listado.`,
  );
  const dia = NOMBRE_DIA[hoy.diaSemana];

  // ---------------------------------------------------------------- act + assert (UI)
  await iniciarSesion(page, 'funcionario');

  let turnoHoy: TurnoDTO | undefined = previo;
  if (crear) {
    await test.step('alta por UI', async () => {
      await irA(page, 'Alta de turno', '/funcionario/alta-turno');
      await expect(page.getByText('Datos del turno')).toBeVisible();
      await completarFormulario(page, dia);

      const alta = esperarRespuesta(page, 'POST', /\/api\/turnos$/);
      await page.getByRole('button', { name: 'Dar de alta turno' }).click();
      const resp = await alta;
      expect(resp.status(), `[runId ${runId}] POST /api/turnos debía responder 201`).toBe(201);
      turnoHoy = (await resp.json()) as TurnoDTO;

      await expect(page.getByText('Turno dado de alta. Ya está disponible para reservar órdenes.')).toBeVisible();
      await expect(page.getByRole('group', { name: /^Turno registrado/ })).toHaveAccessibleName(
        `Turno registrado Día ${dia} Horario 14:00 a 20:30 Médico ${MUNDO.medico.nombre} ` +
          `Especialidad ${MUNDO.especialidad} Consultorio Consultorio 901 Números disponibles 13`,
      );
    });
  }

  await test.step('el turno aparece en el listado con badge «Disponible»', async () => {
    await irA(page, 'Suspender turno', '/funcionario/suspender-turno');
    const tarjeta = await tarjetaTurno(page, MUNDO.medico.nombre, `${dia} · 14:00 a 20:30`);
    await expect(tarjeta.imagen).toHaveAccessibleName(
      new RegExp(`${MUNDO.medico.nombre} — ${MUNDO.especialidad} Disponible ${dia} · 14:00 a 20:30 · Consultorio 901`),
    );
  });

  await test.step('assert por API: HABILITADO con 13 números', async () => {
    const habilitados = await mundo.funcionario.turnosPorEstado('HABILITADO');
    const turno = habilitados.find((t) => t.id === turnoHoy!.id);
    expect(turno, `[runId ${runId}] el turno #${turnoHoy!.id} debía estar HABILITADO`).toBeDefined();
    expect(turno!.diaSemana).toBe(hoy.diaSemana);
    expect(turno!.horaInicio).toBe(horaInicio);
    expect(turno!.horaFin).toBe(horaFin);
    expect(turno!.medicoId).toBe(mundo.medicoId);
    expect(turno!.capacidadMaxima).toBe(13);
  });

  // §7.4 — caso negativo: la misma franja otra vez → 409 con el detail del backend.
  await test.step('conflicto: la misma franja devuelve 409 y se muestra verbatim', async () => {
    await irA(page, 'Alta de turno', '/funcionario/alta-turno');
    await completarFormulario(page, dia);
    const alta = esperarRespuesta(page, 'POST', /\/api\/turnos$/);
    await page.getByRole('button', { name: 'Dar de alta turno' }).click();
    const resp = await alta;
    expect(resp.status()).toBe(409);
    // El turno repetido choca en médico Y consultorio; el backend informa el primer
    // eje que valida (hoy, el consultorio). Las dos frases son el contrato del 409.
    const { detail } = (await resp.json()) as { detail: string };
    expect([
      'El médico ya tiene un turno asignado en ese día y horario.',
      'El consultorio ya está ocupado en ese día y horario.',
    ]).toContain(detail);
    anotar(`T1: el 409 informó «${detail}».`);
    await expect(page.getByText(detail)).toBeVisible();
  });
});

async function completarFormulario(page: import('@playwright/test').Page, dia: string) {
  await elegirOpcion(page, 'Día de la semana', dia);
  await elegirOpcion(page, 'Especialidad', MUNDO.especialidad);
  await elegirHora(page, 'Hora de inicio', 14, 0);
  await elegirHora(page, 'Hora de fin', 20, 30);
  await expect(page.getByText('Números que se asignarán: 13 (1 cada 30 minutos)')).toBeVisible();
  await elegirOpcion(page, 'Médico', MUNDO.medico.nombre);
  await elegirOpcion(page, 'Consultorio', /901/);
}
