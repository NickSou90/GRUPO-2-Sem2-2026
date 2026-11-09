enum EstadoTurno { habilitado, suspendidoTemporal, suspendidoPermanente }

// Datos de lectura tomados de TurnoDTO y ReservaOrden, sin operaciones clínicas.
class TurnoSemanal {
  const TurnoSemanal({
    required this.id,
    required this.medicoId,
    required this.diaSemana,
    required this.horaInicio,
    required this.horaFin,
    required this.estado,
    this.especialidad,
    this.consultorio,
  });

  final int id;
  final int medicoId;
  final String diaSemana;
  final String horaInicio;
  final String horaFin;
  final EstadoTurno estado;
  final String? especialidad;
  final String? consultorio;
}

class ReservaOrden {
  const ReservaOrden({
    this.id,
    this.cedulaPaciente,
    required this.turnoId,
    required this.fecha,
    required this.numero,
    this.hora,
    this.paciente,
    this.medico,
    this.especialidad,
    this.consultorio,
  });

  final int? id;
  final String? cedulaPaciente;
  final int turnoId;
  final DateTime fecha;
  final int numero;
  final String? hora;
  final String? paciente;
  final String? medico;
  final String? especialidad;
  final String? consultorio;
}
