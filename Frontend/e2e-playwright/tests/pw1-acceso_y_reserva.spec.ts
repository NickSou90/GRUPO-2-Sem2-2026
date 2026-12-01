import { expect, test, type Locator, type Page } from '@playwright/test';

import { esperarBackend, ingresarPorApi, type ClienteApi, type TurnoDTO } from '../harness/e2e_api';
import { runId } from '../harness/e2e_env';
import {
  diaDelMes,
  fechaHoraUi,
  fechaLargaConDia,
  horaActualBackend,
  horaHHmm,
  hoyBackend,
  indiceMes,
  indiceMesDeTitulo,
  NOMBRES_MESES,
  sumarDias,
  tituloMes,
} from '../harness/fechas';
import {
  abrirLanding,
  boton,
  conCaptura,
  esperarSinAvisoServidor,
  iniciarSesion,
  irPorNavbar,
  TEXTOS,
  texto,
} from '../harness/e2e_ui';

/**
 * T1 — CU 1.1 (feliz) + CU 2.2 completo + cancelación de teardown (RF-09).
 * Brief PW1 §7. Arrange/asserts de sello por API real; Act por UI real.
 */

// Mundo E2E (docs/briefs/e2e-cuentas.md): nombres estables, cero IDs fijos.
const ESPECIALIDAD_E2E = 'E2E Medicina General';
const MEDICO_E2E = 'Marcelo E2E Medico';
const DIA_TURNO_E2E = 'VIERNES';
const HORA_INICIO_TURNO_E2E = '09:00';
const VENTANA_AGENDA_DIAS = 28; // DIAS_AGENDA_POR_DEFECTO (TurnoService)

interface Eleccion {
  turno: TurnoDTO;
  medicoId: number;
  fecha: string; // AAAA-MM-DD
  hora: string; // HH:mm
}

/** Texto visible de un nodo de semántica (aria-label o contenido). */
async function textoDe(locator: Locator): Promise<string> {
  return locator.evaluate((el) => (el.getAttribute('aria-label') ?? el.textContent ?? '').trim());
}

/**
 * Contenedor más interno que incluye TODOS los textos dados (p. ej. la
 * tarjeta de una reserva). Se filtra por contenido accesible, sin depender
 * de tags internos de Flutter.
 */
function contenedorCon(page: Page, textos: (string | RegExp)[]): Locator {
  let candidato = page.locator('body *');
  for (const t of textos) candidato = candidato.filter({ has: texto(page, t) });
  return candidato.last();
}

// -- Arrange por API (§7.1) -----------------------------------------------------

async function prepararMundo(paciente: ClienteApi, funcionario: ClienteApi, medico: ClienteApi): Promise<Eleccion> {
  const medicoId = Number((await medico.quienSoy()).usuarioId);

  // 2. Turno E2E por su identidad completa: médico + VIERNES + 09:00.
  const turnos = await funcionario.turnosHabilitadosTodos();
  const turno = turnos.find(
    (t) => t.medicoId === medicoId && t.diaSemana === DIA_TURNO_E2E && horaHHmm(t.horaInicio) === HORA_INICIO_TURNO_E2E,
  );
  if (!turno) {
    throw new Error(
      `[runId ${runId}] No se encontró el turno E2E (médico ${medicoId}, ${DIA_TURNO_E2E} ${HORA_INICIO_TURNO_E2E}) ` +
        `entre ${turnos.length} turnos HABILITADOS. Revise la provisión del mundo E2E (docs/briefs/e2e-cuentas.md §3).`,
    );
  }

  // 5. Self-healing: reservas activas del paciente en el turno E2E que haya
  //    dejado un run interrumpido → se cancelan por API antes de calcular la
  //    agenda (así sus cupos vuelven a estar libres).
  const restos = (await paciente.reservas()).filter((r) => r.turnoId === turno.id && r.estado === 'RESERVADO');
  for (const resto of restos) {
    await paciente.cancelarReserva(resto.id);
    test.info().annotations.push({
      type: 'limpieza inicial',
      description: `Se canceló por API la reserva ${resto.id} (${resto.fecha} ${horaHHmm(resto.hora)}) de un run anterior.`,
    });
  }

  // 3. Agenda de la ventana [hoy, hoy+27] en el reloj del backend.
  const hoy = hoyBackend();
  const hasta = sumarDias(hoy, VENTANA_AGENDA_DIAS - 1);
  const agenda = await paciente.agenda(turno.id, hoy, hasta);
  const ahora = horaActualBackend();
  const dias = (agenda.find((a) => a.turnoId === turno.id)?.dias ?? [])
    .map((d) => ({
      fecha: d.fecha,
      // El backend no corta las horas ya pasadas de hoy: se filtran acá.
      horas: d.horasDisponibles.map(horaHHmm).filter((h) => d.fecha !== hoy || h > ahora).sort(),
    }))
    .filter((d) => d.horas.length > 0)
    .sort((a, b) => a.fecha.localeCompare(b.fecha));
  if (dias.length === 0) {
    throw new Error(
      `[runId ${runId}] El turno E2E ${turno.id} no tiene horas disponibles entre ${hoy} y ${hasta} (cupo agotado en toda la ventana).`,
    );
  }

  // 4. Último día disponible (cancelable por RN-05) y su última hora libre.
  const ultimo = dias[dias.length - 1];
  return { turno, medicoId, fecha: ultimo.fecha, hora: ultimo.horas[ultimo.horas.length - 1] };
}

// -- Test ---------------------------------------------------------------------------

test('[PW1] [e2e] CU 1.1 + CU 2.2: el paciente inicia sesión, reserva y cancela', async ({ page }, testInfo) => {
  testInfo.annotations.push({ type: 'runId', description: runId });

  // ---- Precondiciones (arrange por API, fail-fast) ----
  await esperarBackend();
  const paciente = await ingresarPorApi('paciente');
  const funcionario = await ingresarPorApi('funcionario');
  const medico = await ingresarPorApi('medico');
  let eleccion: Eleccion;
  try {
    eleccion = await prepararMundo(paciente, funcionario, medico);
  } finally {
    await funcionario.cerrar();
    await medico.cerrar();
  }
  const { fecha, hora, medicoId } = eleccion;
  const fechaHora = fechaHoraUi(fecha, hora);
  testInfo.annotations.push({
    type: 'elección',
    description: `turno ${eleccion.turno.id}, ${fecha} ${hora} («${fechaHora}»)`,
  });

  let reservaId: number | undefined;
  try {
    // ---- 1. Acceso ----
    await conCaptura(page, testInfo, '1-acceso', async () => {
      await abrirLanding(page);
      await expect(texto(page, TEXTOS.heroTitulo)).toBeVisible();
      await expect(texto(page, TEXTOS.tarjetaLoginTitulo)).toBeVisible();
      await esperarSinAvisoServidor(page);
    });

    // ---- 2. Login por UI (CU 1.1) ----
    await conCaptura(page, testInfo, '2-login', async () => {
      await iniciarSesion(page, 'paciente');
      await page.waitForURL('**/#/paciente');
      await expect(page).toHaveURL(/#\/paciente$/);
      await expect(texto(page, TEXTOS.tituloInicioPaciente)).toBeVisible();
    });

    // ---- 3. Ir a reservar ----
    await conCaptura(page, testInfo, '3-ir-a-reservar', async () => {
      await irPorNavbar(page, 'Reservar orden');
      await page.waitForURL('**/#/paciente/reservar-orden');
      await expect(texto(page, 'Reservar Orden')).toBeVisible();
      await expect(texto(page, 'Seleccione su consulta médica')).toBeVisible();
    });

    // ---- 4. Especialidad ----
    await conCaptura(page, testInfo, '4-especialidad', async () => {
      await boton(page, /Seleccionar especialidad/)
        .or(texto(page, 'Seleccionar especialidad'))
        .first()
        .click();
      const patron = new RegExp(`^${ESPECIALIDAD_E2E}`);
      const opcion = page
        .getByRole('menuitem', { name: patron })
        .or(boton(page, patron))
        .or(page.getByText(patron))
        .first();
      await expect(opcion, `La especialidad «${ESPECIALIDAD_E2E}» no aparece entre las opciones.`).toBeVisible();
      const nombreOpcion = await textoDe(opcion);
      expect(
        nombreOpcion,
        `La opción «${nombreOpcion}» trae marca de pase: la especialidad E2E está mal provisionada (debe ser requiere_pase = false).`,
      ).toBe(ESPECIALIDAD_E2E);
      await opcion.click();
      await expect(texto(page, 'Esta especialidad no requiere pase.')).toBeVisible();
    });

    // ---- 5. Médico ----
    await conCaptura(page, testInfo, '5-medico', async () => {
      // La tarjeta (InkWell) fusiona sus textos en un solo nodo accesible.
      const tarjeta = texto(page, new RegExp(MEDICO_E2E));
      await expect(tarjeta, `No aparece la tarjeta del médico «${MEDICO_E2E}».`).toBeVisible();
      // Con regex, `getByText` matchea por subcadena: vale tanto si la línea
      // vive en su propio nodo como si está fusionada con el nombre.
      await expect(
        texto(page, /Próximo disponible: |\d+ horarios? libres?/),
        'La tarjeta del médico no muestra «Próximo disponible: …» ni el contador de horarios libres.',
      ).toBeVisible();
      await tarjeta.click();
    });

    // ---- 6. Calendario ----
    await conCaptura(page, testInfo, '6-calendario', async () => {
      await expect(texto(page, 'Horarios disponibles')).toBeVisible();
      await expect(texto(page, 'Elija un día en verde para ver sus horarios.')).toBeVisible();

      const patronTitulo = new RegExp(`^(${NOMBRES_MESES.map((m) => m[0].toUpperCase() + m.slice(1)).join('|')}) \\d{4}$`);
      const tituloVisible = texto(page, patronTitulo);
      const objetivo = indiceMes(fecha);
      for (let paso = 0; paso < 3; paso++) {
        await expect(tituloVisible).toBeVisible();
        const actual = indiceMesDeTitulo(await textoDe(tituloVisible));
        if (actual === objetivo) break;
        if (actual === null) throw new Error('No se pudo leer el mes visible del calendario.');
        const flecha = boton(page, actual < objetivo ? 'Mes siguiente' : 'Mes anterior');
        await expect(
          flecha,
          `La flecha para ir a «${tituloMes(fecha)}» está deshabilitada: el día elegido quedó fuera de la agenda.`,
        ).toBeEnabled();
        await flecha.click();
      }
      await expect(texto(page, tituloMes(fecha)), `El calendario no llegó al mes «${tituloMes(fecha)}».`).toBeVisible();

      const d = diaDelMes(fecha);
      const celda = boton(page, new RegExp(`^${d}, \\d+ horarios?$`));
      if (!(await celda.isVisible())) {
        const estado = texto(page, new RegExp(`^${d}, `));
        const detalle = (await estado.count()) > 0 ? await textoDe(estado) : 'sin celda';
        throw new Error(`El día ${fecha} ya no está disponible en el calendario (celda: «${detalle}»).`);
      }
      await celda.click();
      await expect(texto(page, new RegExp(`^${fechaLargaConDia(fecha)} · \\d+ horarios?$`))).toBeVisible();
      await expect(boton(page, hora).or(page.getByText(hora, { exact: true })).first()).toBeVisible();
    });

    // ---- 7. Hora ----
    await conCaptura(page, testInfo, '7-hora', async () => {
      await boton(page, hora).or(page.getByText(hora, { exact: true })).first().click();
      await expect(texto(page, 'Fecha y horario elegidos')).toBeVisible();
      await expect(texto(page, fechaHora), `El resumen no muestra «${fechaHora}».`).toBeVisible();
    });

    // ---- 8. Confirmar (cierre CU 2.2) ----
    reservaId = await conCaptura(page, testInfo, '8-confirmar', async () => {
      const [respuesta] = await Promise.all([
        page.waitForResponse((r) => r.url().includes('/api/reservas') && r.request().method() === 'POST', { timeout: 60_000 }),
        boton(page, 'Confirmar Reserva').click(),
      ]);
      if (respuesta.status() !== 201) {
        const cuerpo = await respuesta.text().catch(() => '');
        throw new Error(`POST /api/reservas respondió HTTP ${respuesta.status()} (se esperaba 201): ${cuerpo}`);
      }
      const idApi = Number(((await respuesta.json()) as { id: number }).id);

      await page.waitForURL('**/#/paciente/reserva-confirmada');
      await expect(texto(page, '¡Reserva Confirmada!')).toBeVisible();
      await expect(texto(page, 'Su consulta médica fue agendada correctamente.')).toBeVisible();
      await expect(texto(page, 'Detalles de la Reserva')).toBeVisible();
      for (const [etiqueta, valor] of [
        ['Especialidad', ESPECIALIDAD_E2E],
        ['Médico', MEDICO_E2E],
        ['Día y Hora', fechaHora],
        ['Estado', 'Confirmada'],
      ] as const) {
        await expect(texto(page, etiqueta), `Falta el campo «${etiqueta}».`).toBeVisible();
        await expect(texto(page, valor), `El campo «${etiqueta}» no muestra «${valor}».`).toBeVisible();
      }

      const codigo = texto(page, /^Código: \d+$/);
      await expect(codigo).toBeVisible();
      const idUi = Number(/^Código: (\d+)$/.exec(await textoDe(codigo))?.[1]);
      expect(idUi, 'El código de la pantalla no coincide con el id que devolvió POST /api/reservas.').toBe(idApi);
      return idUi;
    });
    const id = reservaId;
    testInfo.annotations.push({ type: 'reserva', description: `id ${id}` });

    // ---- 9. Listado (RF-10 de paso) ----
    const tarjetaReserva = contenedorCon(page, [`MS-${id}`, 'Confirmada']);
    await conCaptura(page, testInfo, '9-listado', async () => {
      await irPorNavbar(page, 'Reservas');
      await page.waitForURL('**/#/paciente/reservas-vigentes');
      await expect(texto(page, 'Próximas')).toBeVisible();
      await expect(texto(page, 'Reservas próximas')).toBeVisible();
      await expect(texto(page, /^\d+ reservas?$/)).toBeVisible();
      await expect(texto(page, `MS-${id}`), `No aparece la reserva MS-${id} en «Reservas próximas».`).toBeVisible();
      await expect(tarjetaReserva, `La reserva MS-${id} no muestra el badge «Confirmada».`).toBeVisible();
    });

    // ---- 10. Assert por API (sello) ----
    await conCaptura(page, testInfo, '10-api-reservado', async () => {
      const reserva = await paciente.reservaPorId(id);
      expect(reserva.estado, 'Estado en el backend').toBe('RESERVADO');
      expect(reserva.fecha, 'Fecha en el backend').toBe(fecha);
      expect(horaHHmm(reserva.hora), 'Hora en el backend').toBe(hora);
      expect(reserva.medico?.id, 'Médico en el backend').toBe(medicoId);
      expect(reserva.pase, 'Pase en el backend (la especialidad E2E no requiere pase)').toBeNull();
    });

    // ---- 11. Cancelar (teardown, RF-09) ----
    await conCaptura(page, testInfo, '11-cancelar', async () => {
      await boton(tarjetaReserva, 'Cancelar').click();
      await expect(texto(page, 'Cancelar reserva')).toBeVisible();
      await expect(boton(page, 'Volver')).toBeVisible();
      const [respuesta] = await Promise.all([
        page.waitForResponse(
          (r) => r.url().includes(`/api/reservas/${id}`) && r.request().method() === 'DELETE',
          { timeout: 60_000 },
        ),
        boton(page, 'Confirmar cancelación').click(),
      ]);
      expect(respuesta.status(), `DELETE /api/reservas/${id} debía responder 204.`).toBe(204);
      await expect(texto(page, 'La reserva fue cancelada.')).toBeVisible();
      // Puede seguir en «Pasadas» con badge «Cancelada»: no es fallo.
      await expect(texto(page, `MS-${id}`), `La reserva MS-${id} sigue en «Reservas próximas».`).toBeHidden();
    });

    // ---- 12. Assert por API ----
    await conCaptura(page, testInfo, '12-api-cancelado', async () => {
      const reserva = await paciente.reservaPorId(id);
      expect(reserva.estado, 'Estado en el backend tras cancelar').toBe('CANCELADO');
    });
    reservaId = undefined; // ya cancelada: no hace falta red de seguridad
  } finally {
    // Red de seguridad: si el test cayó después de reservar, se cancela por
    // API para no dejar cupo tomado (la próxima corrida igual se autolimpia).
    if (reservaId !== undefined) {
      await paciente.cancelarReserva(reservaId).catch((e: unknown) => {
        console.warn(`[runId ${runId}] No se pudo cancelar por API la reserva ${reservaId}: ${String(e)}`);
      });
    }
    await paciente.cerrar();
  }
});
