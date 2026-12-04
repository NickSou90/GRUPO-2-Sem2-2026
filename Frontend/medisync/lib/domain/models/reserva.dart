import '../../l10n/idioma_app.dart';

// ignore_for_file: constant_identifier_names
//
// Reserva de orden (CU 2.2). Contrato del backend `ReservaDTO` mergeado en
// `main` (ReservaController, PR #18): el estado viaja con nombres EXACTOS.
// `EstadoReserva` backend: {RESERVADO, CANCELADO, EMITIDO, EXPIRADO} — las etiquetas de
// presentación («Confirmada»...) se exponen vía `etiqueta`. Mapeo único.
class Reserva {
  const Reserva({
    required this.id,
    required this.turnoId,
    required this.fecha,
    required this.numeroEnTurno,
    required this.estado,
    this.medicoId,
    this.especialidadId,
    this.pacienteId,
    this.nombreMedico,
    this.urlFotoMedico,
    this.nombreEspecialidad,
    this.nombreConsultorio,
  });

  final int id; // `ReservaDTO.id` (Long) — es el «Código» del ticket
  final int turnoId;
  final DateTime fecha; // `LocalDate` `yyyy-MM-dd` en transporte
  final int numeroEnTurno; // asignado por el backend (correlativo turno+fecha)
  final EstadoReserva estado;
  final int? medicoId;
  final int? especialidadId;
  final int? pacienteId;

  /// Solo en el detalle (`ReservaDetalleDTO.medico`): nombre y apellido del
  /// médico y la URL firmada (dura pocos minutos) de su foto; `null` si el
  /// transporte no los trae (la presentación resuelve por contexto).
  final String? nombreMedico;
  final String? urlFotoMedico;

  /// Solo en el detalle (`ReservaDetalleDTO.especialidad/consultorio`): así
  /// las reservas de turnos que ya no están habilitados no caen a
  /// «Consultorio ?» / «Especialidad `#<id>`».
  final String? nombreEspecialidad;
  final String? nombreConsultorio;

  factory Reserva.fromJson(Map<String, Object?> json) {
    return Reserva(
      id: (json['id']! as num).toInt(),
      turnoId: (json['turnoId']! as num).toInt(),
      fecha: DateTime.parse(json['fecha']! as String),
      numeroEnTurno: (json['numeroEnTurno']! as num).toInt(),
      estado: EstadoReserva.desdeJson(json['estado']! as String),
      medicoId: _intOpcional(json['medicoId']),
      especialidadId: _intOpcional(json['especialidadId']),
      pacienteId: _intOpcional(json['pacienteId']),
    );
  }

  static int? _intOpcional(Object? valor) =>
      valor == null ? null : (valor as num).toInt();
}

enum EstadoReserva {
  RESERVADO,
  CANCELADO,
  EMITIDO,
  /// RN-15: no se presentó en ventanilla en plazo; el backend la expira solo.
  EXPIRADO;

  /// Texto del badge en el idioma activo; el transporte usa `name`.
  String get etiqueta => switch (this) {
    EstadoReserva.RESERVADO => textosActuales.pacConfirmada,
    EstadoReserva.CANCELADO => textosActuales.domCancelada,
    EstadoReserva.EMITIDO => textosActuales.domEmitida,
    EstadoReserva.EXPIRADO => textosActuales.domExpirada,
  };

  static EstadoReserva desdeJson(String valor) => switch (valor) {
        'RESERVADO' => RESERVADO,
        'CANCELADO' => CANCELADO,
        'EMITIDO' => EMITIDO,
        'EXPIRADO' => EXPIRADO,
        _ => throw ArgumentError('EstadoReserva no reconocido: $valor'),
      };
}

/// Datos del paciente para el bloque «Datos del Paciente» del ticket.
/// El `ReservaDTO` NO los trae; los provee el repo (demo en la fase visual,
/// sesión real cuando exista el CU 1.1). Null → la sección no se muestra.
class DatosPacienteReserva {
  const DatosPacienteReserva({
    required this.nombre,
    required this.cedula,
    required this.correo,
  });

  final String nombre;
  final String cedula;
  final String correo;
}
