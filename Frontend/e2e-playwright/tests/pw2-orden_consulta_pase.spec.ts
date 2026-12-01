import { readFileSync } from 'node:fs';
import { expect, test } from '@playwright/test';
import {
  ahoraMontevideo,
  anotar,
  buscarTurnoE2E,
  cargarMundo,
  fechaCorta,
  fechaDdMmAaaa,
  fechaLarga,
  horaCorta,
  minutosDe,
  type ReservaDTO,
  type TurnoDTO,
} from '../harness/e2e_api';
import { MUNDO, runId } from '../harness/e2e_env';
import { cambiarARol, escribir, esperarRespuesta, iniciarSesion, irA, nombreAccesible } from '../harness/e2e_ui';

/**
 * PW2 T3 — CU 3.4.3 Emitir orden (RF-23) + CU 3.5.1 Registrar consulta (RF-16)
 * + CU 3.5.2 Otorgar pase (RF-17). Del presentarse en ventanilla al pase visible
 * en «Mis pases», con descarga real del PDF.
 *
 * Margen de la reserva del día (brief §5.4): 120 min. Solo para depurar fuera de
 * horario se puede bajar con E2E_MARGEN_RESERVA_MINUTOS (mínimo 30: la emisión
 * cierra 15 min antes de la hora reservada).
 */
const MARGEN_MIN = Math.max(30, Number(process.env.E2E_MARGEN_RESERVA_MINUTOS ?? 120));

test('[PW2] [e2e] T3 — emisión con PDF, consulta y pase entre roles (CU 3.4.3 · 3.5.1 · 3.5.2)', async ({
  page,
}, testInfo) => {
  // ---------------------------------------------------------------- arrange (API)
  const mundo = await cargarMundo();
  const hoy = ahoraMontevideo();
  const cedula = MUNDO.paciente.ci;

  // §9.1.2 — turno del día por su identidad completa; fallback self-healing por API.
  let turnoHoy: TurnoDTO | undefined = await buscarTurnoE2E(mundo, hoy.diaSemana, MUNDO.turnoDelDia.horaInicio);
  if (!turnoHoy) {
    turnoHoy = await mundo.funcionario.darAltaTurno({
      diaSemana: hoy.diaSemana,
      horaInicio: MUNDO.turnoDelDia.horaInicio,
      horaFin: MUNDO.turnoDelDia.horaFin,
      medicoId: mundo.medicoId,
      especialidadId: mundo.especialidadId,
      consultorioId: mundo.consultorioId,
    });
    anotar(`T3 (self-healing): no había turno del día; se creó por API el #${turnoHoy.id}.`);
  }

  // Self-healing: una corrida interrumpida pudo dejar la reserva de hoy en RESERVADO
  // (no se puede cancelar: falta < 48 h, RN-05) → se reutiliza si sigue en plazo.
  const previas = (await mundo.paciente.misReservas()).filter(
    (r) => r.turnoId === turnoHoy!.id && r.fecha === hoy.fecha && r.estado !== 'CANCELADO',
  );
  // Una reserva ya EMITIDA sin consulta (corrida cortada tras la Fase A) permite
  // retomar desde la Fase B; con consulta ya registrada no hay forma de repetir hoy.
  const conConsulta = new Set((await mundo.medico.consultasRealizadas(cedula)).map((c) => c.reservaId));
  const retomable = (r: (typeof previas)[number]) =>
    (r.estado === 'RESERVADO' && minutosDe(r.hora ?? '00:00') - hoy.minutos >= 30) ||
    (r.estado === 'EMITIDO' && !conConsulta.has(r.id));
  const bloqueante = previas.find((r) => !retomable(r));
  if (bloqueante) {
    throw new Error(
      `[runId ${runId}] El paciente E2E ya tiene la reserva #${bloqueante.id} (${bloqueante.estado}, ${bloqueante.hora}) ` +
        'en el turno del día de hoy, ya consumida o fuera de plazo, y el backend no admite otra reserva ' +
        'del mismo turno en la misma fecha. T3 se puede volver a correr mañana.',
    );
  }

  // §5.4 — el último número de hoy a ≥ margen de ahora (la agenda no corta las horas pasadas).
  const [agenda] = await mundo.paciente.agenda(turnoHoy.id, hoy.fecha, hoy.fecha);
  const libres = (agenda?.dias.find((d) => d.fecha === hoy.fecha)?.horasDisponibles ?? []).map(horaCorta);
  const candidatas = libres.filter((h) => minutosDe(h) - hoy.minutos >= MARGEN_MIN);
  if (candidatas.length === 0 && previas.length === 0) {
    const limite = minutosDe('20:00') - MARGEN_MIN;
    const hhmm = `${String(Math.floor(limite / 60)).padStart(2, '0')}:${String(limite % 60).padStart(2, '0')}`;
    throw new Error(
      `[runId ${runId}] No hay horario del turno del día con ≥ ${MARGEN_MIN / 60} h de antelación: ` +
        `corré el test antes de las ${hhmm}. (Libres hoy: ${libres.join(', ') || 'ninguno'})`,
    );
  }
  let reservaId: number;
  let hora: string;
  let numeroEnTurno: number;
  let yaEmitida = false;
  if (previas.length > 0) {
    reservaId = previas[0].id;
    hora = horaCorta(previas[0].hora!);
    numeroEnTurno = previas[0].numeroEnTurno;
    yaEmitida = previas[0].estado === 'EMITIDO';
    anotar(
      `T3 (self-healing): se reutiliza la reserva ${previas[0].estado} #${reservaId} de hoy a las ${hora}` +
        (yaEmitida ? ' — la Fase A ya se cumplió en una corrida anterior y se omite.' : '.'),
    );
  } else {
    hora = candidatas[candidatas.length - 1];
    const reserva: ReservaDTO = await mundo.paciente.reservar(turnoHoy.id, hoy.fecha, `${hora}:00`);
    reservaId = reserva.id;
    numeroEnTurno = reserva.numeroEnTurno;
    anotar(`T3: reserva #${reservaId} de hoy ${hoy.fecha} a las ${hora} (número ${numeroEnTurno}).`);
  }

  // ---------------------------------------------------------------- Fase A: emitir orden (funcionario)
  await iniciarSesion(page, yaEmitida ? 'medico' : 'funcionario');

  if (!yaEmitida) await test.step('A — emitir la orden con descarga real del PDF (CU 3.4.3)', async () => {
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
      `Va a emitir la orden de ${MUNDO.paciente.nombre} para ${MUNDO.especialidad}. Esta acción no se puede deshacer.`,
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
  if (!yaEmitida) await cambiarARol(page, 'medico');
  let consultaId = 0;

  await test.step('B — la reserva emitida aparece en «Crear Consulta»', async () => {
    const pendientes = esperarRespuesta(page, 'GET', '/api/consultas/pendientes', 200);
    await irA(page, 'Crear Consulta', '/medico/crear-consulta');
    await pendientes;
    await expect(page.getByText('Crear Consulta', { exact: true }).first()).toBeVisible();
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
      ['Motivo de la consulta *', 'Describa el motivo expresado por el paciente o causa de la atención...'],
      ['Diagnóstico *', 'Diagnóstico clínico, hallazgos médicos o impresión diagnóstica...'],
      ['Tratamiento indicado *', 'Medicamentos, dosis, pautas terapéuticas o procedimientos a seguir...'],
      ['Instrucciones de seguimiento *', 'Pautas de alarma, cuidados complementarios, fecha prevista de próximo control...'],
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
