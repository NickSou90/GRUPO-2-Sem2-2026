// Semilla demo de TURNOS, PASES y catálogo de especialidades del CU 2.2
// (plan móvil 2 §5) — port fiel de los datos de los mockups:
//   · `Mock-Ups-mediSync/src/turnos.js`: `obtenerTurnos` (8 turnos semanales)
//     y `MEDICOS_TURNO`.
//   · `Mock-Ups-mediSync/src/pases.js`: `PASES_INICIALES` (pases del
//     paciente demo) y `tienePaseVigente`.
//   · Flag `requierePase` de las especialidades del catálogo
//     (`especialidades.js`/seed del CU: Psiquiatría y Cardiología lo exigen).
//
// Sin red ni backend; el día de la conexión estos datos desaparecen y entra
// el repo HTTP a través de la interface congelada. Los tests inyectan
// variantes (pases, turnos) por constructor del mock sin tocar este archivo.
//
// Los ids/identificadores repiten el formato del mockup («turno-1», «pac-01»)
// — los modelos del repo móvil son String (ver ReservaPaciente).
import '../../domain/models/disponibilidad.dart';
import '../../domain/models/reserva_paciente.dart';
import '../../domain/models/turno.dart' show DiaSemana;

// ---------------------------------------------------------------------------
// Turnos demo de la agenda (`turnos.js · obtenerTurnos`)
// ---------------------------------------------------------------------------

/// Suspensión de un turno demo (`turnos.js`: `{tipo, desde, hasta}`).
class SuspensionTurnoDemo {
  const SuspensionTurnoDemo({required this.desde, this.hasta});

  /// Primera fecha suspendida (incluida).
  final DateTime desde;

  /// Última fecha suspendida (incluida); null en la permanente.
  final DateTime? hasta;
}

/// Turno semanal habilitado para reservar (`turnos.js`). Los horarios usan el
/// formato «HH:mm» de presentación del mockup y [diaSemana] el enum transporte
/// real (`DiaSemana`, sin acentos) del repo.
class TurnoDemo {
  const TurnoDemo({
    required this.id,
    required this.diaSemana,
    required this.horaInicio,
    required this.horaFin,
    required this.medico,
    required this.especialidad,
    required this.consultorio,
    required this.maxNumeros,
    this.suspension,
  });

  final String id;
  final DiaSemana diaSemana;
  final String horaInicio; // «09:00»
  final String horaFin;
  final String medico; // nombre de presentación (modo demo)
  final String especialidad;
  final String consultorio; // «Consultorio 3»

  /// Cantidad de números de la franja (capacidad diaria del turno).
  final int maxNumeros;

  final SuspensionTurnoDemo? suspension;
}

/// `turnoDisponibleEnFecha` de `turnos.js`: la fecha está fuera de la
/// suspensión si es anterior a `desde` o posterior a `hasta` (con solo
/// fechas — la comparación ignora la hora del día).
bool turnoDisponibleEnFecha(SuspensionTurnoDemo? suspension, DateTime fecha) {
  if (suspension == null) return true;
  final dia = soloFecha(fecha);
  final desde = soloFecha(suspension.desde);
  if (dia.isBefore(desde)) return true;
  final hasta = suspension.hasta;
  return hasta != null && soloFecha(hasta).isBefore(dia);
}

/// Los 8 turnos demo de `turnos.js · obtenerTurnos` (suspensiones null).
const List<TurnoDemo> turnosDemo = [
  TurnoDemo(
    id: 'turno-1',
    diaSemana: DiaSemana.MIERCOLES,
    horaInicio: '09:00',
    horaFin: '12:00',
    medico: 'Dr. Orlando Fernández',
    especialidad: 'Terapia',
    consultorio: 'Consultorio 3',
    maxNumeros: 12,
  ),
  TurnoDemo(
    id: 'turno-2',
    diaSemana: DiaSemana.JUEVES,
    horaInicio: '14:00',
    horaFin: '18:00',
    medico: 'Dra. Laura Méndez',
    especialidad: 'Oftalmología',
    consultorio: 'Consultorio 5',
    maxNumeros: 16,
  ),
  TurnoDemo(
    id: 'turno-3',
    diaSemana: DiaSemana.VIERNES,
    horaInicio: '09:00',
    horaFin: '12:00',
    medico: 'Dra. María Ortega',
    especialidad: 'Pediatría',
    consultorio: 'Consultorio 1',
    maxNumeros: 12,
  ),
  TurnoDemo(
    id: 'turno-4',
    diaSemana: DiaSemana.JUEVES,
    horaInicio: '08:00',
    horaFin: '12:00',
    medico: 'Dr. Felipe Benítez',
    especialidad: 'Terapia',
    consultorio: 'Consultorio 2',
    maxNumeros: 16,
  ),
  TurnoDemo(
    id: 'turno-5',
    diaSemana: DiaSemana.JUEVES,
    horaInicio: '09:00',
    horaFin: '12:00',
    medico: 'Dr. Enrique Ramírez',
    especialidad: 'Pediatría',
    consultorio: 'Consultorio 1',
    maxNumeros: 12,
  ),
  TurnoDemo(
    id: 'turno-6',
    diaSemana: DiaSemana.VIERNES,
    horaInicio: '09:00',
    horaFin: '12:00',
    medico: 'Dr. Andrés Silva',
    especialidad: 'Psiquiatría',
    consultorio: 'Consultorio 4',
    maxNumeros: 12,
  ),
  TurnoDemo(
    id: 'turno-7',
    diaSemana: DiaSemana.JUEVES,
    horaInicio: '09:00',
    horaFin: '12:00',
    medico: 'Dra. Sofía Castro',
    especialidad: 'Psicología',
    consultorio: 'Consultorio 6',
    maxNumeros: 12,
  ),
  TurnoDemo(
    id: 'turno-8',
    diaSemana: DiaSemana.MIERCOLES,
    horaInicio: '08:00',
    horaFin: '12:00',
    medico: 'Dr. Gonzalo Morales',
    especialidad: 'Urología',
    consultorio: 'Consultorio 5',
    maxNumeros: 16,
  ),
];

// ---------------------------------------------------------------------------
// Especialidades del catálogo con flag de pase
// ---------------------------------------------------------------------------

/// Especialidades del catálogo (`especialidades.js` + ajuste demo del plan web
/// CU 2.2) cuyo acceso requiere un pase médico vigente. Cardiología no tiene
/// turnos demo (no aparece en el dropdown), pero tiene pase demo (pases.js).
const Set<String> especialidadesQueRequierenPaseDemo = {
  'Psiquiatría',
  'Cardiología',
};

/// Check normalizado del flag (`turnos.js` compara sin mayúsculas/espacios
/// extra: equivalente al `normalizarNombreEspecialidad` del mockup).
bool especialidadRequierePase(String especialidad) {
  final normalizada = especialidad.trim().toLowerCase();
  for (final nombre in especialidadesQueRequierenPaseDemo) {
    if (nombre.toLowerCase() == normalizada) return true;
  }
  return false;
}

// ---------------------------------------------------------------------------
// Pases demo (`pases.js · PASES_INICIALES` + `tienePaseVigente`)
// ---------------------------------------------------------------------------

/// Pase médico demo con la forma mínima que requiere el chequeo del mockup.
class PaseDemo {
  const PaseDemo({
    required this.id,
    required this.pacienteId,
    required this.especialidadDestino,
    required this.fechaVencimiento,
  });

  final String id; // «pase-01»
  final String pacienteId; // «pac-01»
  final String especialidadDestino;
  final DateTime fechaVencimiento; // solo fecha (comparación por día)
}

/// `PASES_INICIALES` de `pases.js`: dos pases vigentes del paciente demo
/// (Cardiología hasta el 31/12/2026 y Oftalmología hasta el 30/11/2026).
/// Psiquiatría —la especialidad del 409 de pase— NO tiene pase demo.
/// (`final`: `DateTime` no es const-constructible en Dart.)
final List<PaseDemo> pasesDemo = [
  PaseDemo(
    id: 'pase-01',
    pacienteId: 'pac-01',
    especialidadDestino: 'Cardiología',
    fechaVencimiento: DateTime(2026, 12, 31),
  ),
  PaseDemo(
    id: 'pase-02',
    pacienteId: 'pac-01',
    especialidadDestino: 'Oftalmología',
    fechaVencimiento: DateTime(2026, 11, 30),
  ),
];

/// `tienePaseVigente` de `pases.js`: existe un pase del paciente hacia la
/// especialidad (comparación sin mayúsculas/espacios) con vencimiento hoy o
/// posterior (comparación por fecha, no por hora).
bool tienePaseVigente(
  List<PaseDemo> pases, {
  required String pacienteId,
  required String especialidad,
  required DateTime ahora,
}) {
  final hoy = soloFecha(ahora);
  final especialidadNormalizada = especialidad.trim().toLowerCase();
  return pases.any(
    (pase) =>
        pase.pacienteId == pacienteId &&
        pase.especialidadDestino.trim().toLowerCase() ==
            especialidadNormalizada &&
        !pase.fechaVencimiento.isBefore(hoy),
  );
}

// ---------------------------------------------------------------------------
// Helpers de la grilla del turno (compartidos por el mock del CU 2.2 y el
// visor de agenda: función única, cero duplicación de la matemática del
// mockup `turnos.js`).
// ---------------------------------------------------------------------------

/// Minutos desde las 00:00 de una hora «HH:mm» (o «HH:mm:ss»: toma HH:mm).
int minutosDe(String hora) {
  final partes = hora.split(':');
  return (int.tryParse(partes.first) ?? 0) * 60 +
      (partes.length > 1 ? (int.tryParse(partes[1]) ?? 0) : 0);
}

/// «09:30» desde minutos transcurridos del día.
String horaDeMinutos(int minuto) =>
    '${_dosDigitos(minuto ~/ 60)}:${_dosDigitos(minuto % 60)}';

String _dosDigitos(int valor) => valor.toString().padLeft(2, '0');

/// Minuto de inicio de la franja con [numero] (1..maxNumeros) del turno:
/// `inicio + floor((numero - 1) * (fin - inicio) / maxNumeros)`
/// (`obtenerHorariosReservables` de `turnos.js`). null si el turno no
/// reparte números válidos.
int? minutoDeFranja(TurnoDemo turno, int numero) {
  final inicio = minutosDe(turno.horaInicio);
  final fin = minutosDe(turno.horaFin);
  if (turno.maxNumeros < 1 || fin <= inicio) return null;
  return inicio + ((numero - 1) * (fin - inicio)) ~/ turno.maxNumeros;
}

/// Fecha a medianoche local (comparaciones por día).
DateTime soloFecha(DateTime fecha) =>
    DateTime(fecha.year, fecha.month, fecha.day);

/// Dart weekday: LUNES=1 … DOMINGO=7 (coincide con `DiaSemana.index + 1`).
int diaDe(DiaSemana dia) => dia.index + 1;

/// Fechas (solo día) dentro del horizonte de 28 días en que el turno abre
/// (`turnos.js`: bucle de 28 días con el día del turno y sin suspensiones).
List<DateTime> fechasDeTurno(TurnoDemo turno, {required DateTime ahora}) {
  final dias = <DateTime>[];
  final hoy = soloFecha(ahora);
  for (var i = 0; i < 28; i++) {
    final fecha = hoy.add(Duration(days: i));
    if (fecha.weekday != diaDe(turno.diaSemana)) continue;
    if (!turnoDisponibleEnFecha(turno.suspension, fecha)) continue;
    dias.add(fecha);
  }
  return dias;
}

/// Slots reservables del turno en [fecha] (que debe ser día del turno y no
/// suspendida): la franja se divide en `maxNumeros` slots con su número,
/// futuros respecto a [ahora] y sin ocupación demo (por número o por
/// fecha-hora, igual criterio que `obtenerHorariosReservables` de
/// `turnos.js`). Con el turno sin números válidos devuelve vacío.
List<HorarioDisponible> horariosReservablesEn(
  TurnoDemo turno,
  DateTime fecha, {
  required DateTime ahora,
  required List<ReservaPaciente> ocupadas,
}) {
  final reservasTurno =
      ocupadas
          .where(
            (reserva) =>
                reserva.turnoId == turno.id &&
                reserva.estado == EstadoReservaPaciente.confirmada &&
                soloFecha(reserva.fecha) == soloFecha(fecha),
          )
          .toList(growable: false);
  final horas = <HorarioDisponible>[];
  for (var numero = 1; numero <= turno.maxNumeros; numero++) {
    final minuto = minutoDeFranja(turno, numero);
    if (minuto == null) break;
    final franja = DateTime(
      fecha.year,
      fecha.month,
      fecha.day,
      minuto ~/ 60,
      minuto % 60,
    );
    if (!franja.isAfter(ahora)) continue;
    final ocupada = reservasTurno.any(
      (reserva) => reserva.numero == numero || reserva.fecha == franja,
    );
    if (ocupada) continue;
    horas.add(
      HorarioDisponible(
        turnoId: turno.id,
        fecha: fecha,
        hora: horaDeMinutos(minuto),
        numero: numero,
      ),
    );
  }
  return horas;
}
