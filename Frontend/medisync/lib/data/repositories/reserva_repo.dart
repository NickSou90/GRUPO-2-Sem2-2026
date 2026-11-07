// Fuente de datos de la reserva del paciente — CU 2.2.
// ReservaRepoHttp usa ApiClient sin acoplar las pantallas al transporte.
// Contrato: POST /api/reservas
// con {turnoId, fecha, hora} → 201 ReservaDTO (la hora la eligió el
// paciente, D-5; el backend valida grilla + ocupación + cupo y asigna
// numeroEnTurno). Los errores ApiError SE PROPAGAN siempre tal como salen
// del repo (ErrorConflicto 409, ErrorNoEncontrado 404, ErrorSesion 401/403,
// ...): la UI hace `on ApiError catch` y muestra `mensajeDeBackend` tal
// cual (RNF-09).
import '../../domain/models/catalogo_reserva.dart';
import '../../domain/models/disponibilidad.dart';
import '../../domain/models/reserva.dart';

abstract interface class ReservaRepo {
  /// Catálogo para la pantalla: especialidades (nombre + requierePase) y
  /// consultorios (id + nombre de presentación).
  /// GET /api/especialidades + GET /api/consultorios.
  Future<CatalogoReserva> cargarCatalogo();

  /// Turnos de la agenda visibles para el paciente (solo HABILITADO).
  /// HTTP: iteración de consultorios `GET /api/turnos?consultorioId=` con
  /// `pagina/tamano/orden`.
  Future<List<TurnoReservable>> listarTurnosHabilitados();

  /// Horarios de un turno: fechas (horizonte de 28 días), franjas divididas
  /// por `capacidadMaxima` entre horaInicio y horaFin (excluye fin), horas
  /// pasadas y franjas de hoy a menos de 15 min (RN-06) excluidas, fechas de
  /// suspensión excluidas y ocupadas por reservas removidas. El algoritmo
  /// sirve de regla de presentación; el backend valida el POST (409/404).
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno);

  /// POST /api/reservas con {turnoId, fecha, hora} — la hora la eligió el
  /// paciente (D-5, congelada con P3/P4): viaja 'HH:mm:ss' y el backend
  /// valida grilla + ocupación + cupo y asigna numeroEnTurno. Devuelve el
  /// `Reserva` del 201 (ReservaDTO). Jamás silencia errores: propaga `ApiError`.
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String
    hora, // 'HH:mm:ss' — venir de HorarioDisponible.horaTransporte
  });

  /// Datos del paciente para el ticket cuando están disponibles.
  /// HTTP devuelve null mientras la sesión no incluya la cédula.
  Future<DatosPacienteReserva?> datosDelPaciente();
}
