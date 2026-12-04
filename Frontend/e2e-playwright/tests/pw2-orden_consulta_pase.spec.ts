import { readFileSync } from 'node:fs';
import { expect, test } from '@playwright/test';
import {
  ahoraMontevideo,
  anotar,
  cargarMundo,
  fechaCorta,
  fechaDdMmAaaa,
  fechaLarga,
  type MundoE2E,
  type TurnoDTO,
} from '../harness/e2e_api';
import { MUNDO, runId } from '../harness/e2e_env';
import {
  aMinutos,
  esperarHastaPasadaLaMedianoche,
  type Franja,
  hhmm,
  primeraFranjaLibre,
  quedanHorariosHoy,
} from '../harness/e2e_reloj';
import { cambiarARol, escribir, esperarRespuesta, iniciarSesion, irA, nombreAccesible } from '../harness/e2e_ui';

/**
 * PW2 T3 — CU 3.4.3 Emitir orden (RF-23) + CU 3.5.1 Registrar consulta (RF-16)
 * + CU 3.5.2 Otorgar pase (RF-17). Del presentarse en ventanilla al pase visible
 * en «Mis pases», con descarga real del PDF.
 *
 * Corre cualquier día, a cualquier hora y las veces que haga falta (política en
 * docs/briefs/e2e-cuentas.md):
 * - La emisión vale solo el día de la reserva y hasta 15 min antes de su hora
 *   (RN-06): se reserva HOY la primera hora libre a ≥ MARGEN_MIN de ahora.
 * - El backend admite una reserva por paciente, turno y fecha: si el turno del día
 *   (T1) ya se usó hoy o no tiene una hora a tiempo, se usa un «turno de corrida»
 *   de 30 min, que se recicla entre corridas (habilitar con cambios) y se suspende
 *   al terminar.
 * - Pasadas las 22:35 no queda ninguna hora de hoy (el último número posible es a
 *   las 23:00): el test espera solo hasta las 00:00:30.
 *
 * E2E_MARGEN_RESERVA_MINUTOS ajusta el margen (mínimo 20: la reserva y la emisión
 * tienen que pasar antes de `hora − 15 min`).
 */
const MARGEN_MIN = Math.max(20, Number(process.env.E2E_MARGEN_RESERVA_MINUTOS ?? 25));

/** Duración de un turno de corrida: un solo número. */
const DURACION_TURNO_CORRIDA = 30;

let mundoTeardown: MundoE2E | undefined;
let turnoDeCorrida: TurnoDTO | undefined;

// El turno de corrida vuelve a quedar suspendido (fuera del catálogo del paciente),
// pase lo que pase en el test.
test.afterEach(async () => {
  if (!mundoTeardown || !turnoDeCorrida) return;
  const id = turnoDeCorrida.id;
  turnoDeCorrida = undefined;
  await mundoTeardown.funcionario.suspenderTurno(id, 'PERMANENTE').then(
    () => anotar(`T3 teardown: turno de corrida #${id} suspendido (queda para reciclar).`),
    (e: unknown) => anotar(`T3 teardown: no se pudo suspender el turno de corrida #${id}: ${String(e)}`),
  );
});

test('[PW2] [e2e] T3 — emisión con PDF, consulta y pase entre roles (CU 3.4.3 · 3.5.1 · 3.5.2)', async ({
  page,
}, testInfo) => {
  // ---------------------------------------------------------------- arrange (API)
  if (!quedanHorariosHoy(ahoraMontevideo().minutos, MARGEN_MIN)) {
    await esperarHastaPasadaLaMedianoche(
      testInfo,
      `T3: hoy ya no queda una hora reservable con ${MARGEN_MIN} min de margen (la última es a las 23:00)`,
    );
  }
  const mundo = await cargarMundo();
  mundoTeardown = mundo;
  const hoy = ahoraMontevideo();
  const cedula = MUNDO.paciente.ci;

  const { turno, hora } = await elegirTurnoYHora(mundo, hoy);
  const reserva = await mundo.paciente.reservar(turno.id, hoy.fecha, `${hora}:00`);
  const reservaId = reserva.id;
  const numeroEnTurno = reserva.numeroEnTurno;
  anotar(`T3: reserva #${reservaId} de hoy ${hoy.fecha} a las ${hora} en el turno #${turno.id} (número ${numeroEnTurno}).`);

  // ---------------------------------------------------------------- Fase A: emitir orden (funcionario)
  await iniciarSesion(page, 'funcionario');

  await test.step('A — emitir la orden con descarga real del PDF (CU 3.4.3)', async () => {
    const busquedaInicial = esperarRespuesta(page, 'GET', '/api/reservas/pendientes-emision');
    await irA(page, 'Emitir orden', '/funcionario/emitir-orden');
    await busquedaInicial; // la vista busca sola al cargar: se espera esa respuesta primero
    await expect(page.getByText('FUNCIONARIO · ATENCIÓN EN VENTANILLA')).toBeVisible();
    await expect(page.getByText('Emitir orden', { exact: true }).first()).toBeVisible();

    const buscar = page.getByRole('group', { name: 'Buscar reservas de hoy' });
    await escribir(page, buscar.getByRole('textbox', { name: 'Cédula' }), cedula);
    const busqueda = esperarRespuesta(page, 'GET', '/api/reservas/pendientes-emision', 200);
    await buscar.getByRole('button', { name: 'Buscar reservas' }).click();
    await busqueda;

    const tarjeta = page.getByRole('group', { name: new RegExp(`^Reserva encontrada · ${reservaId} `) });
    await expect(tarjeta).toBeVisible();
    const nombre = await nombreAccesible(tarjeta);
    expect(nombre).toContain('Lista para emitir');
    expect(nombre).toContain(`Paciente ${MUNDO.paciente.nombre}`);
    expect(nombre).toContain(`Médico ${MUNDO.medico.nombre}`);
    expect(nombre).toContain(`Fecha y hora ${fechaLarga(hoy.fecha)} a las ${hora}`);

    const descargaPromesa = page.waitForEvent('download', { timeout: 60_000 });
    const emision = esperarRespuesta(page, 'POST', `/api/reservas/${reservaId}/emitir`);
    await tarjeta.getByRole('button', { name: 'Emitir y descargar PDF' }).click();
    // El diálogo de confirmación aparece SIEMPRE: se confirma dentro de las esperas.
    const dialogo = page.getByRole('alertdialog');
    await expect(dialogo).toContainText(
      `Vas a emitir la orden de ${MUNDO.paciente.nombre} para ${MUNDO.especialidad}. Esta acción no se puede deshacer.`,
    );
    await dialogo.getByRole('button', { name: 'Emitir orden' }).click();
    const respEmision = await emision;
    expect(respEmision.status(), `[runId ${runId}] la emisión debía responder 200`).toBe(200);

    const descarga = await descargaPromesa;
    expect(descarga.suggestedFilename()).toBe(`orden-${reservaId}.pdf`);
    const destino = testInfo.outputPath(`orden-${reservaId}.pdf`);
    await descarga.saveAs(destino);
    expect(readFileSync(destino).subarray(0, 4).toString('latin1'), 'el archivo descargado debe ser un PDF').toBe('%PDF');

    await expect(page.getByText('Orden emitida y PDF descargado.')).toBeVisible();
  });

  await test.step('A — assert por API: la reserva queda EMITIDO', async () => {
    // GET /reservas/{id} lo admite solo el PACIENTE dueño (ReservaController).
    const detalle = await mundo.paciente.reserva(reservaId);
    expect(detalle.estado).toBe('EMITIDO');
  });

  // ---------------------------------------------------------------- Fase B: consulta + pase (médico)
  await cambiarARol(page, 'medico');
  let consultaId = 0;

  await test.step('B — la reserva emitida aparece en «Crear consulta»', async () => {
    const pendientes = esperarRespuesta(page, 'GET', '/api/consultas/pendientes', 200);
    await irA(page, 'Crear consulta', '/medico/crear-consulta');
    await pendientes;
    await expect(page.getByText('Crear consulta', { exact: true }).first()).toBeVisible();
    // La fila es un botón: «Hoy · <Día> d/m/aaaa <paciente> CI <ci> · HH:mm · Número n · <esp> · Consultorio N».
    const fila = page.getByRole('button', {
      name: new RegExp(
        `^Hoy · .*${MUNDO.paciente.nombre}.*CI ${cedula} · ${hora} · Número ${numeroEnTurno} · ` +
          `${MUNDO.especialidad} · Consultorio 901`,
      ),
    });
    await expect(fila).toBeVisible();
    // Búsqueda opcional por cédula: la fila sigue visible.
    await escribir(page, page.getByRole('textbox', { name: 'Buscar paciente por nombre o cédula' }), cedula);
    await expect(fila).toBeVisible();
    await fila.click();
    await page.waitForURL(`**/#/medico/crear-consulta/${reservaId}`);
  });

  await test.step('B — completar la consulta (CU 3.5.1) y agregar un pase (CU 3.5.2)', async () => {
    await expect(page.getByText('Registrar datos de consulta médica')).toBeVisible();
    await expect(page.getByText('Datos de la consulta realizada', { exact: true })).toBeVisible();
    await expect(page.getByText('Pases', { exact: true }).first()).toBeVisible();

    // La etiqueta «… *» es un nodo aparte del campo (deuda de a11y: no está asociada);
    // el campo se expone con su hint (registrar_consulta_medica_view.dart).
    const campos: [string, string][] = [
      ['Motivo de la consulta *', 'Describe el motivo expresado por el paciente o causa de la atención…'],
      ['Diagnóstico *', 'Diagnóstico clínico, hallazgos médicos o impresión diagnóstica…'],
      ['Tratamiento indicado *', 'Medicamentos, dosis, pautas terapéuticas o procedimientos a seguir…'],
      ['Instrucciones de seguimiento *', 'Pautas de alarma, cuidados complementarios, fecha prevista de próximo control…'],
    ];
    // Al escribir, el hint desaparece y el campo se queda sin nombre; además la sección
    // de antecedentes carga después y agrega campos. Por eso cada campo se ubica como
    // el primer campo de texto que sigue a su etiqueta en el árbol accesible.
    for (const [etiqueta, hint] of campos) {
      const rotulo = page.getByRole('button', { name: etiqueta, exact: true });
      await expect(rotulo).toBeVisible();
      const campo = rotulo.locator('xpath=(following::*[self::input or self::textarea])[1]');
      await expect(campo).toHaveAttribute('aria-label', hint);
      await escribir(page, campo, `E2E runId ${runId} — ${etiqueta.replace(' *', '')}`);
    }

    await page.getByRole('button', { name: 'Agregar pase' }).click();
    await expect(page.getByText('Nuevo pase')).toBeVisible();
    await escribir(page, page.getByRole('textbox', { name: 'Buscar especialidad' }), 'Cardiología');
    await page.getByRole('button', { name: /^Cardiología\b.*Derivación a otra especialidad/ }).first().click();
    await page.getByRole('button', { name: 'Agregar a la lista' }).click();

    // seccion_pases.dart: el campo «Meses» arranca VACÍO (no hay vigencia por defecto)
    // y «Vence el d/m/aaaa» aparece recién con un valor válido. Se eligen 3 meses con
    // «Un mes más» (vacío → 1 → 2 → 3).
    const meses = 3;
    const vigencia = page.getByRole('alertdialog');
    await expect(vigencia).toContainText('Vigencia del pase');
    await expect(vigencia).toContainText('Cardiología');
    for (let i = 0; i < meses; i++) await vigencia.getByRole('button', { name: 'Un mes más' }).click();
    await expect(vigencia).toContainText(/Vence el \d{1,2}\/\d{1,2}\/\d{4}/);
    const vence = /Vence el (\d{1,2}\/\d{1,2}\/\d{4})/.exec((await vigencia.textContent()) ?? '')![1];
    await vigencia.getByRole('button', { name: 'Agregar' }).click();

    await expect(page.getByText(new RegExp(`· ${meses} mes(es)? · Vence el ${vence!.replace(/\//g, '\\/')} · Se otorga al confirmar`))).toBeVisible();
    testInfo.annotations.push({ type: 'pase', description: `Cardiología · ${meses} meses · vence ${vence}` });
    (testInfo as unknown as { venceCorto: string }).venceCorto = vence!;

    const registro = esperarRespuesta(page, 'POST', /\/api\/consultas$/);
    await page.getByRole('button', { name: 'Confirmar y registrar consulta' }).click();
    const resp = await registro;
    expect(resp.status(), `[runId ${runId}] POST /api/consultas debía responder 201`).toBe(201);
    consultaId = ((await resp.json()) as { id: number }).id;
    await expect(page.getByText(`Consulta médica #${consultaId} registrada con éxito con 1 pase.`).first()).toBeVisible();
  });

  await test.step('B — assert por API: la consulta del día tiene pase', async () => {
    const consultas = await mundo.medico.consultasRealizadas(cedula);
    const consulta = consultas.find((c) => c.reservaId === reservaId);
    expect(consulta, `[runId ${runId}] la consulta de la reserva #${reservaId} debía figurar`).toBeDefined();
    expect(consulta!.consultaId).toBe(consultaId);
    expect(consulta!.cantidadPases).toBeGreaterThanOrEqual(1);
  });

  // ---------------------------------------------------------------- Fase C: el paciente ve el pase
  await cambiarARol(page, 'paciente');

  await test.step('C — «Mis pases» muestra el pase vigente (RF-17)', async () => {
    const pases = await mundo.paciente.misPases();
    const pase = pases
      .filter((p) => p.especialidad.nombre === 'Cardiología' && p.medico === MUNDO.medico.nombre)
      .sort((a, b) => b.id - a.id)[0];
    expect(pase, `[runId ${runId}] el paciente debía tener un pase a Cardiología de ${MUNDO.medico.nombre}`).toBeDefined();
    expect(pase.estado).toBe('HABILITADO');
    expect(pase.vigente).toBe(true);
    const venceCorto = (testInfo as unknown as { venceCorto: string }).venceCorto;
    expect(fechaCorta(pase.fechaVencimiento)).toBe(venceCorto);

    await irA(page, 'Mis pases', '/paciente/pases');
    const tarjeta = page.getByText(new RegExp(`Cardiología.*Vigente.*Vence el ${fechaDdMmAaaa(pase.fechaVencimiento).replace(/\//g, '\\/')}.*Otorgado por ${MUNDO.medico.nombre}`));
    await expect(tarjeta.first()).toBeVisible();
    anotar(
      `T3 datos residuales: reserva #${reservaId} EMITIDO, consulta #${consultaId}, pase #${pase.id} HABILITADO ` +
        `(Cardiología, vence ${pase.fechaVencimiento}).`,
    );
  });
});

// ------------------------------------------------------------------ elección de turno y hora

/** Franja del turno del día de T1: queda reservada aunque T1 todavía no lo haya creado. */
const FRANJA_TURNO_DEL_DIA: Franja = {
  inicio: aMinutos(MUNDO.turnoDelDia.horaInicio),
  fin: aMinutos(MUNDO.turnoDelDia.horaFin),
};

const franjaDe = (t: TurnoDTO): Franja => ({ inicio: aMinutos(t.horaInicio), fin: aMinutos(t.horaFin) });

/**
 * Turno y hora para reservar HOY, a ≥ MARGEN_MIN de ahora:
 * 1. un turno HABILITADO de hoy del médico E2E (el del día de T1 o uno de corrida)
 *    con una hora libre a tiempo, en el que el paciente todavía no reservó hoy;
 * 2. si no hay, un turno de corrida de 30 min en la primera franja libre de hoy:
 *    se recicla uno suspendido (habilitar con cambios de día y franja) o, si todos
 *    se usaron hoy, se crea uno nuevo.
 * El turno VIERNES del mundo no se usa (es de PW1 y de T2). Tampoco se repite una
 * hora en la que el paciente ya tenga reserva hoy, para que la fila del médico en
 * «Crear consulta» sea única.
 */
async function elegirTurnoYHora(m: MundoE2E, hoy: ReturnType<typeof ahoraMontevideo>) {
  // El backend no deja superponer turnos del mismo médico ni del mismo consultorio,
  // en NINGÚN estado (también cuentan los suspendidos).
  const delMundo = (await m.funcionario.turnosTodos()).filter(
    (t) => t.medicoId === m.medicoId || t.consultorioId === m.consultorioId,
  );
  const esTurnoViernes = (t: TurnoDTO) =>
    t.medicoId === m.medicoId &&
    t.diaSemana === MUNDO.turnoViernes.diaSemana &&
    t.horaInicio === MUNDO.turnoViernes.horaInicio;
  const propio = (t: TurnoDTO) =>
    t.medicoId === m.medicoId &&
    t.especialidadId === m.especialidadId &&
    t.consultorioId === m.consultorioId &&
    !esTurnoViernes(t);
  const esDeCorrida = (t: TurnoDTO) => propio(t) && aMinutos(t.horaFin) - aMinutos(t.horaInicio) === DURACION_TURNO_CORRIDA;

  const misReservasDeHoy = (await m.paciente.misReservas()).filter(
    (r) => r.fecha === hoy.fecha && r.estado !== 'CANCELADO',
  );
  const usadosHoy = new Set(misReservasDeHoy.map((r) => r.turnoId));
  const horasTomadas = new Set(misReservasDeHoy.filter((r) => r.hora).map((r) => aMinutos(r.hora!)));
  const desde = hoy.minutos + MARGEN_MIN;

  // 1. Turno habilitado de hoy con una hora libre a tiempo.
  const habilitadosDeHoy = delMundo
    .filter((t) => propio(t) && t.estado === 'HABILITADO' && t.diaSemana === hoy.diaSemana && !usadosHoy.has(t.id))
    .sort((a, b) => aMinutos(a.horaInicio) - aMinutos(b.horaInicio));
  for (const t of habilitadosDeHoy) {
    const [agenda] = await m.paciente.agenda(t.id, hoy.fecha, hoy.fecha);
    const libre = (agenda?.dias.find((d) => d.fecha === hoy.fecha)?.horasDisponibles ?? [])
      .map(aMinutos)
      .sort((a, b) => a - b)
      .find((h) => h >= desde && !horasTomadas.has(h));
    if (libre !== undefined) {
      if (esDeCorrida(t)) turnoDeCorrida = t;
      return { turno: t, hora: hhmm(libre) };
    }
  }

  // 2. Turno de corrida en la primera franja libre de hoy.
  const reciclable = delMundo
    .filter((t) => esDeCorrida(t) && !usadosHoy.has(t.id))
    .sort((a, b) => Number(a.estado === 'HABILITADO') - Number(b.estado === 'HABILITADO'))[0];
  const ocupadas = [
    FRANJA_TURNO_DEL_DIA,
    ...delMundo.filter((t) => t.diaSemana === hoy.diaSemana && t.id !== reciclable?.id).map(franjaDe),
  ];
  const inicio = primeraFranjaLibre(desde, ocupadas, horasTomadas);
  if (inicio === undefined) {
    throw new Error(
      `[runId ${runId}] No queda hoy una franja libre a ≥ ${MARGEN_MIN} min para un turno de corrida: ` +
        `las corridas anteriores de hoy ya usaron las que quedaban hasta las 23:00. ` +
        `Vuelve a correr T3 después de las 00:00.`,
    );
  }
  const franja = {
    diaSemana: hoy.diaSemana,
    horaInicio: `${hhmm(inicio)}:00`,
    horaFin: `${hhmm(inicio + DURACION_TURNO_CORRIDA)}:00`,
  };
  if (reciclable) {
    // Solo se habilita (y se mueve) un turno suspendido.
    if (reciclable.estado === 'HABILITADO') await m.funcionario.suspenderTurno(reciclable.id, 'PERMANENTE');
    turnoDeCorrida = await m.funcionario.habilitarTurno(reciclable.id, franja);
    anotar(`T3: turno de corrida #${reciclable.id} reciclado a ${hoy.diaSemana} ${hhmm(inicio)}.`);
  } else {
    turnoDeCorrida = await m.funcionario.darAltaTurno({
      ...franja,
      medicoId: m.medicoId,
      especialidadId: m.especialidadId,
      consultorioId: m.consultorioId,
    });
    anotar(`T3: turno de corrida #${turnoDeCorrida.id} creado para ${hoy.diaSemana} ${hhmm(inicio)}.`);
  }
  return { turno: turnoDeCorrida, hora: hhmm(inicio) };
}
