/// Estado de una reserva de orden del paciente, visto desde la agenda del
/// portal (`turnos.js` del mockup usa "confirmada"). Los demás estados que
/// defina el plan CU 2.2 (cancelada, pendiente de emisión…) se agregan SIN
/// cambiar nada de este archivo ya usado por el portal.
enum EstadoReservaPaciente { confirmada }

/// Reserva de orden del paciente (dominio del CU 2.2, plan móvil 0 §5.5):
/// identificador visible "MS-XXXXX", el turno del que proviene, el profesional
/// y el lugar, la fecha y hora exactas y el número de orden del turno.
///
/// Los ids son `String` porque el mockup los modela así (`MS-74921`,
/// `turno-1`); el plan de conexión consolidará con los DTO reales.
/// Inmutable y sin lógica, siguiendo el estilo de los modelos del repo.
class ReservaPaciente {
  const ReservaPaciente({
    required this.id,
    required this.turnoId,
    required this.pacienteId,
    required this.medico,
    required this.especialidad,
    required this.consultorio,
    required this.fecha,
    required this.numero,
    this.estado = EstadoReservaPaciente.confirmada,
  });

  /// Identificador visible de la orden (p. ej. "MS-74921").
  final String id;

  /// Turno semanal del que salió la reserva (p. ej. "turno-1").
  final String turnoId;

  /// Paciente dueño de la reserva (filtra el repo: solo las suyas).
  final String pacienteId;

  final String medico;
  final String especialidad;
  final String consultorio;

  /// Fecha y hora de la consulta (usa la hora, no solo el día).
  final DateTime fecha;

  /// Número de orden dentro del turno (1..maxNumeros).
  final int numero;

  final EstadoReservaPaciente estado;
}
