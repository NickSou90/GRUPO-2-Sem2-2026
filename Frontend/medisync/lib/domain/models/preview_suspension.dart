// ignore_for_file: constant_identifier_names
//
// Los enums de transporte usan MAYÚSCULAS porque envían nombres EXACTOS del
// backend (DiaSemana, EstadoTurno, TipoSuspension, EstadoReserva) — contrato.
// Modelos de la suspensión en dos pasos — CONTRATO CONGELADO CU 4.1/4.2.
// Fuente: `PreviewSuspensionDTO`, `ReservaDeTurnoDTO`, `TipoSuspension`,
// `EstadoReserva` del backend (día 0) y `BRIEF_F2_Frontend_CU4.1_CU4.2.md`.

import 'turno.dart';
import 'url_foto.dart';
import '../../l10n/idioma_app.dart';

/// `EstadoReserva` backend: {RESERVADO, CANCELADO, EMITIDO, EXPIRADO}.
enum EstadoReserva {
  RESERVADO,
  CANCELADO,
  EMITIDO,
  EXPIRADO;

  String get etiqueta => switch (this) {
    EstadoReserva.RESERVADO => textosActuales.domReservado,
    EstadoReserva.CANCELADO => textosActuales.domCancelado,
    EstadoReserva.EMITIDO => textosActuales.domEmitido,
    EstadoReserva.EXPIRADO => textosActuales.domExpirado,
  };

  static EstadoReserva desdeJson(String valor) {
    for (final estado in values) {
      if (estado.name == valor) {
        return estado;
      }
    }
    throw ArgumentError('EstadoReserva no reconocido: $valor');
  }
}

/// `ReservaDeTurnoDTO` backend: reservaId, numeroEnTurno, nombrePaciente,
/// cedulaPaciente, estado, pacienteId.
/// ⚠ Divergencia a congelar con P3: el mock-up muestra además la fecha/hora
/// de la reserva; el contrato actual NO la trae — se muestra solo lo que viaja.
class ReservaDeTurno {
  const ReservaDeTurno({
    required this.reservaId,
    required this.numeroEnTurno,
    required this.nombrePaciente,
    required this.cedulaPaciente,
    required this.estado,
    required this.pacienteId,
    this.urlFotoPaciente,
  });

  final int reservaId;
  final int numeroEnTurno;
  final String nombrePaciente;
  final String cedulaPaciente;
  final EstadoReserva estado;
  final int pacienteId;

  /// URL firmada (dura pocos minutos) de la foto del paciente; `null` sin foto.
  final String? urlFotoPaciente;

  factory ReservaDeTurno.fromJson(Map<String, Object?> json) {
    return ReservaDeTurno(
      reservaId: (json['reservaId'] as num).toInt(),
      numeroEnTurno: (json['numeroEnTurno'] as num).toInt(),
      nombrePaciente: json['nombrePaciente']! as String,
      cedulaPaciente: json['cedulaPaciente']! as String,
      estado: EstadoReserva.desdeJson(json['estado']! as String),
      pacienteId: (json['pacienteId'] as num).toInt(),
      urlFotoPaciente: urlFotoDe(json['urlFotoPaciente']),
    );
  }
}

/// `PreviewSuspensionDTO` backend: turno, tipo, fechaEntradaEnVigor,
/// reservasAfectadas, huellaReservasConfirmadas.
class PreviewSuspension {
  const PreviewSuspension({
    required this.turno,
    required this.tipo,
    required this.fechaEntradaEnVigor,
    required this.reservasAfectadas,
    this.huellaReservasConfirmadas,
  });

  final Turno turno;
  final TipoSuspension tipo;

  /// `LocalDate` backend, formato yyyy-MM-dd (America/Montevideo).
  /// Sin reservas activas futuras: es HOY (aplicación inmediata, paso 4.1A).
  final String fechaEntradaEnVigor;
  final List<ReservaDeTurno> reservasAfectadas;

  /// Huella de las reservas pendientes que el backend marca en el preview y
  /// EXIGE reenviar en la confirmación (`SuspenderTurnoRequest`); si las
  /// reservas cambiaron, la confirmación se rechazó con 400. El mock puede
  /// omitirla (null): el backend real siempre la envía.
  final String? huellaReservasConfirmadas;

  factory PreviewSuspension.fromJson(Map<String, Object?> json) {
    return PreviewSuspension(
      turno: Turno.fromJson(json['turno']! as Map<String, Object?>),
      tipo: TipoSuspension.desdeJson(json['tipo']! as String),
      fechaEntradaEnVigor: json['fechaEntradaEnVigor']! as String,
      reservasAfectadas: (json['reservasAfectadas'] as List<Object?>)
          .whereType<Map<String, Object?>>()
          .map(ReservaDeTurno.fromJson)
          .toList(),
      huellaReservasConfirmadas: json['huellaReservasConfirmadas'] as String?,
    );
  }
}
