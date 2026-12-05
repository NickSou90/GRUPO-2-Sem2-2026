import { expect, test } from '@playwright/test';
import {
  aMinutos,
  cruzaLaMedianoche,
  type Franja,
  hhmm,
  primeraFranjaLibre,
  quedanHorariosHoy,
} from '../harness/e2e_reloj';

/**
 * [harness] Reglas de reloj de los E2E con horas simuladas: el backend real no deja
 * cambiar su reloj, así que la elección de franja y las esperas se prueban acá para
 * cualquier día y hora. Sin navegador ni backend.
 */

const MARGEN = 25;
const TURNO_DEL_DIA: Franja = { inicio: aMinutos('14:00'), fin: aMinutos('20:30') };
const TURNO_VIERNES: Franja = { inicio: aMinutos('09:00'), fin: aMinutos('12:00') };

/** Hora elegida para un turno de corrida si el test arranca a la hora `ahora`. */
function elegida(ahora: string, ocupadas: Franja[] = [TURNO_DEL_DIA], tomadas: string[] = []) {
  const minuto = primeraFranjaLibre(aMinutos(ahora) + MARGEN, ocupadas, new Set(tomadas.map(aMinutos)));
  return minuto === undefined ? undefined : hhmm(minuto);
}

test('[harness] la franja de corrida es la primera media hora a ≥ margen de ahora', () => {
  expect(elegida('00:00')).toBe('00:30');
  expect(elegida('07:59')).toBe('08:30');
  expect(elegida('10:05')).toBe('10:30');
  expect(elegida('10:06')).toBe('11:00');
});

test('[harness] la franja de corrida saltea el turno del día y el turno VIERNES', () => {
  // Un viernes a la mañana: 09:00–12:00 es del turno VIERNES.
  expect(elegida('08:50', [TURNO_DEL_DIA, TURNO_VIERNES])).toBe('12:00');
  // A la tarde, 14:00–20:30 queda para el turno del día de T1 (exista o no).
  expect(elegida('13:30')).toBe('20:30');
  expect(elegida('19:00')).toBe('20:30');
});

test('[harness] la franja de corrida saltea horas ya reservadas hoy y franjas de otras corridas', () => {
  const corridaAnterior: Franja = { inicio: aMinutos('20:30'), fin: aMinutos('21:00') };
  expect(elegida('19:00', [TURNO_DEL_DIA, corridaAnterior])).toBe('21:00');
  expect(elegida('10:05', [TURNO_DEL_DIA], ['10:30'])).toBe('11:00');
});

test('[harness] la última hora reservable del día es 23:00, hasta las 22:35', () => {
  expect(elegida('22:35')).toBe('23:00');
  expect(elegida('22:36')).toBeUndefined();
  expect(elegida('23:59')).toBeUndefined();
  expect(quedanHorariosHoy(aMinutos('22:35'), MARGEN)).toBe(true);
  expect(quedanHorariosHoy(aMinutos('22:36'), MARGEN)).toBe(false);
  // Pasada la medianoche vuelve a haber horario enseguida.
  expect(quedanHorariosHoy(aMinutos('00:00'), MARGEN)).toBe(true);
});

test('[harness] un spec espera la medianoche solo si no llega a terminar antes', () => {
  expect(cruzaLaMedianoche(aMinutos('23:53'), 6)).toBe(false);
  expect(cruzaLaMedianoche(aMinutos('23:54'), 6)).toBe(true);
  expect(cruzaLaMedianoche(aMinutos('00:00'), 6)).toBe(false);
  expect(cruzaLaMedianoche(aMinutos('12:00'), 6)).toBe(false);
});
