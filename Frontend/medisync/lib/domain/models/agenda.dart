enum EstadoTurno { habilitado, suspendidoTemporal, suspendidoPermanente }

// Datos de lectura de la agenda (TurnoDTO), sin operaciones clínicas.
// El modelo legacy `ReservaOrden` que vivía acá quedó RETIRADO por
// RF-10 web (plan M5 — M.5: la tarjeta «Próxima consulta» consume la
// presentación `VistaReserva` con nombres por contexto; el historial
// completo vive en la pestaña «Reservas» del portal web).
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
