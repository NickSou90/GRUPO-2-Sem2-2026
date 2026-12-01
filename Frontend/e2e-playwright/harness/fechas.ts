/**
 * Fechas de la suite E2E: nada hardcodeado (brief §3.2). Todo se deriva del
 * reloj del backend (`America/Montevideo`) o de sus respuestas.
 *
 * Los formatos de UI replican `lib/ui/paciente/reservar_orden/
 * reservar_orden_view_model.dart` (`textoDelHorario`, `fechaLarga`,
 * `tituloMes`) y `lib/ui/compartidas/fechas_es.dart`.
 */

const ZONA_BACKEND = 'America/Montevideo';

const DIAS = ['Domingo', 'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado'];

const MESES = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

interface PartesFecha {
  anio: number;
  mes: number; // 1-12
  dia: number;
}

function partes(iso: string): PartesFecha {
  const coincide = /^(\d{4})-(\d{2})-(\d{2})$/.exec(iso);
  if (!coincide) throw new Error(`Fecha ISO inválida: «${iso}» (se esperaba AAAA-MM-DD).`);
  return { anio: Number(coincide[1]), mes: Number(coincide[2]), dia: Number(coincide[3]) };
}

function aIso({ anio, mes, dia }: PartesFecha): string {
  return `${anio}-${String(mes).padStart(2, '0')}-${String(dia).padStart(2, '0')}`;
}

/** «Hoy» en el reloj del backend, AAAA-MM-DD. */
export function hoyBackend(): string {
  // en-CA formatea como AAAA-MM-DD.
  return new Intl.DateTimeFormat('en-CA', {
    timeZone: ZONA_BACKEND,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(new Date());
}

/** Hora actual en el reloj del backend, HH:mm. */
export function horaActualBackend(): string {
  return new Intl.DateTimeFormat('en-GB', {
    timeZone: ZONA_BACKEND,
    hour: '2-digit',
    minute: '2-digit',
    hourCycle: 'h23',
  }).format(new Date());
}

/** Suma días a una fecha ISO (aritmética de calendario, sin husos). */
export function sumarDias(iso: string, dias: number): string {
  const { anio, mes, dia } = partes(iso);
  const fecha = new Date(Date.UTC(anio, mes - 1, dia + dias));
  return aIso({ anio: fecha.getUTCFullYear(), mes: fecha.getUTCMonth() + 1, dia: fecha.getUTCDate() });
}

/** Normaliza una hora del backend («09:30» o «09:30:00») a HH:mm. */
export function horaHHmm(hora: string): string {
  return hora.slice(0, 5);
}

/** Día del mes de una fecha ISO (número, sin cero a la izquierda). */
export function diaDelMes(iso: string): number {
  return partes(iso).dia;
}

/** «Viernes 25 de diciembre de 2026». */
export function fechaLargaConDia(iso: string): string {
  const p = partes(iso);
  const diaSemana = DIAS[new Date(Date.UTC(p.anio, p.mes - 1, p.dia)).getUTCDay()];
  return `${diaSemana} ${p.dia} de ${MESES[p.mes - 1]} de ${p.anio}`;
}

/** «Viernes 25 de diciembre de 2026, 11:30» (resumen y confirmación). */
export function fechaHoraUi(iso: string, hora: string): string {
  return `${fechaLargaConDia(iso)}, ${horaHHmm(hora)}`;
}

/** «Diciembre 2026» (título del mes del calendario). */
export function tituloMes(iso: string): string {
  const p = partes(iso);
  const nombre = MESES[p.mes - 1];
  return `${nombre[0].toUpperCase()}${nombre.slice(1)} ${p.anio}`;
}

/** Índice absoluto de mes (para contar cuántas veces avanzar el calendario). */
export function indiceMes(iso: string): number {
  const p = partes(iso);
  return p.anio * 12 + (p.mes - 1);
}

/** Convierte «Diciembre 2026» a índice absoluto de mes, o null si no matchea. */
export function indiceMesDeTitulo(titulo: string): number | null {
  const coincide = /^(\p{L}+) (\d{4})$/u.exec(titulo.trim());
  if (!coincide) return null;
  const mes = MESES.indexOf(coincide[1].toLowerCase());
  return mes < 0 ? null : Number(coincide[2]) * 12 + mes;
}

export const NOMBRES_MESES = MESES;
