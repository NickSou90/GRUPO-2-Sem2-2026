enum EstadoTurno { habilitado, suspendidoTemporal, suspendidoPermanente }

// Datos de lectura de la agenda (TurnoDTO), sin operaciones clínicas.
// `ReservaOrden` sigue vivo acá para la AGENDA MÉDICA (`agenda_medica_repo`,
// con `id` + `cedulaPaciente`); la cara web de RF-10 NO la usa: el historial
// del paciente consume la presentación `VistaReserva` con nombres por
// contexto (tarjeta «Próxima consulta» y pestaña «Reservas» del portal web).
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
    this.especialidadId,
    this.pacienteId,
    this.consultorio,
    this.urlFotoPaciente,
    this.estado,
  });

  /// Especialidad del turno; un pase a ella es una renovación. Null si no vino.
  final int? especialidadId;

  /// Paciente de la reserva (para abrir su historia clínica); null si no vino.
  final int? pacienteId;

  /// Estado de la reserva tal cual el backend (`RESERVADO`, `EMITIDO`);
  /// null si no vino.
  final String? estado;

  /// ¿La orden ya se emitió en ventanilla?
  bool get emitida => estado == 'EMITIDO';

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

  /// URL firmada (dura pocos minutos) de la foto del paciente; `null` sin foto.
  final String? urlFotoPaciente;
}
