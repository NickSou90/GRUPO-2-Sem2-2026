import type { TestInfo } from '@playwright/test';
import { ahoraMontevideo, anotar } from './e2e_api';

/**
 * Reglas de reloj de los E2E. Las funciones puras reciben la hora como parámetro
 * (minutos desde las 00:00 de Montevideo) para poder probarlas con cualquier hora
 * (tests/reloj.spec.ts); las esperas leen el reloj real.
 *
 * Límites que impone el backend:
 * - Los turnos van en punto o y media, con un número cada 30 min y la hora de fin
 *   como máximo 23:30: el último número posible de un día es a las 23:00.
 * - RN-06: se reserva para hoy solo si faltan ≥ 15 min para la hora elegida, y la
 *   orden se emite hasta 15 min antes de esa hora. La reserva y la emisión tienen
 *   que pasar antes de `hora − 15 min`.
 */

/** Inicio del último número posible de un día: 23:00 (el turno más tardío termina 23:30). */
export const ULTIMO_NUMERO_DEL_DIA = 23 * 60;

/** Franja horaria en minutos desde las 00:00: [inicio, fin). */
export interface Franja {
  inicio: number;
  fin: number;
}

/** 545 → "09:05". */
export function hhmm(minutos: number): string {
  return `${String(Math.floor(minutos / 60)).padStart(2, '0')}:${String(minutos % 60).padStart(2, '0')}`;
}

/** "09:05" o "09:05:00" → 545. */
export function aMinutos(hora: string): number {
  const [h, m] = hora.split(':').map(Number);
  return h * 60 + m;
}

/**
 * Primera hora de la grilla (en punto o y media) a partir de `desde` cuya franja de
 * 30 min no choca con `ocupadas` ni está en `horasTomadas`. `undefined` si hoy ya no
 * queda ninguna (la última posible es {@link ULTIMO_NUMERO_DEL_DIA}).
 */
export function primeraFranjaLibre(
  desde: number,
  ocupadas: readonly Franja[],
  horasTomadas: ReadonlySet<number> = new Set(),
): number | undefined {
  for (let hora = Math.ceil(desde / 30) * 30; hora <= ULTIMO_NUMERO_DEL_DIA; hora += 30) {
    if (horasTomadas.has(hora)) continue;
    if (ocupadas.some((f) => hora < f.fin && hora + 30 > f.inicio)) continue;
    return hora;
  }
  return undefined;
}

/** ¿Queda hoy alguna hora reservable con `margen` minutos de anticipación? */
export function quedanHorariosHoy(ahora: number, margen: number): boolean {
  return ahora + margen <= ULTIMO_NUMERO_DEL_DIA;
}

/** ¿Un spec de `duracion` minutos que arranca a la hora `ahora` termina después de la medianoche? */
export function cruzaLaMedianoche(ahora: number, duracion: number): boolean {
  return ahora + duracion >= 24 * 60;
}

/**
 * Espera hasta las 00:00:30 de Montevideo y extiende el timeout del test en lo
 * mismo. Los tokens de API pueden vencer durante la espera: cargar el mundo
 * (`cargarMundo`) DESPUÉS de llamarla.
 */
export async function esperarHastaPasadaLaMedianoche(testInfo: TestInfo, motivo: string): Promise<void> {
  const ahora = ahoraMontevideo();
  const ms = ((24 * 60 - ahora.minutos) * 60 - ahora.segundos + 30) * 1000;
  testInfo.setTimeout(testInfo.timeout + ms);
  anotar(`Reloj: ${motivo}. Se espera ${Math.ceil(ms / 60_000)} min, hasta las 00:00:30.`);
  await new Promise((resolver) => setTimeout(resolver, ms));
}

/**
 * Evita que un spec cruce la medianoche: «hoy» se calcula al arrancar y todas las
 * fechas del spec dependen de eso. Si no llega a terminar antes de las 00:00,
 * espera a que pase (como mucho `duracion` minutos).
 */
export async function evitarCruzarLaMedianoche(testInfo: TestInfo, duracion: number): Promise<void> {
  const { minutos } = ahoraMontevideo();
  if (!cruzaLaMedianoche(minutos, duracion)) return;
  await esperarHastaPasadaLaMedianoche(
    testInfo,
    `faltan ${24 * 60 - minutos} min para la medianoche y el spec dura hasta ${duracion} min`,
  );
}
