// Formato de fecha/hora en español del mockup móvil (es-UY sin `intl`):
// helper propio del plan (`fechas_es.dart`, §5 — sin dependencia nueva).
// Los mismos nombres de día/mes que ya formatea `TarjetaConsulta` del plan 0,
// expuestos como helpers públicos para todo el wizard.

/// Días de la semana en es-UY con mayúscula inicial (p. ej. «Miércoles…»).
const nombresDiasSemana = [
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
  'Domingo',
];

const _nombresMeses = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// «Miércoles» (nombre del día del mockup, `DIAS_TURNO`).
String nombreDiaSemana(DateTime fecha) => nombresDiasSemana[fecha.weekday - 1];

/// «5 de noviembre» (fecha corta de las tarjetas sin el año).
String fechaLargaSinAnio(DateTime fecha) =>
    '${fecha.day} de ${_nombresMeses[fecha.month - 1]}';

/// «5 de noviembre» (fecha corta sin año, con el nombre usado por el plan
/// Móvil 5 §6 M3 para el texto de la selección del rango de fechas de la
/// barra «Pasadas»). Delega en [fechaLargaSinAnio] — única definición — y
/// produce la MISMA forma que `TarjetaConsulta.formatearDiaMes` (mes largo).
String formatearDiaMes(DateTime fecha) => fechaLargaSinAnio(fecha);

/// «5 de noviembre de 2026» (formato `es-UY` de `formatearFechaTurno`).
String fechaLarga(DateTime fecha) =>
    '${fechaLargaSinAnio(fecha)} de ${fecha.year}';

/// «09:30» (hora de franja, `HH:mm`).
String horaCorta(DateTime franja) =>
    '${franja.hour.toString().padLeft(2, '0')}:'
    '${franja.minute.toString().padLeft(2, '0')}';

/// «Miércoles 5 de noviembre de 2026, 09:30» — texto del badge de selección
/// y del resumen (equivalente a `nombreDia + formatearReservaTurno` del
/// mockup). [franja] lleva la hora completa.
String diaYHora(DateTime franja) =>
    '${nombreDiaSemana(franja)} ${fechaLarga(franja)}, ${horaCorta(franja)}';
