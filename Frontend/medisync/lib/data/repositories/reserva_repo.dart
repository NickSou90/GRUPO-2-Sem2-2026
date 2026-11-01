// Fuente de datos de la reserva del paciente — CU 2.2. La FASE VISUAL la
// implementa con ReservaRepoMock; la FASE DE LÓGICA agrega ReservaRepoHttp
// con ApiClient SIN modificar esta interface ni pantallas/VMs. Contrato real
// Futuro: POST /api/reservas con {turnoId, fecha} → 201 ReservaDTO (sin hora).
// Los errores ApiError SE PROPAGAN siempre tal como salen del repo
// (ErrorConflicto 409, ErrorNoEncontrado 404, ErrorSesion 401/403, ...): la UI
// hace `on ApiError catch` y muestra `mensajeDeBackend` tal cual (RNF-09).
import '../../domain/models/catalogo_reserva.dart';
import '../../domain/models/disponibilidad.dart';
import '../../domain/models/reserva.dart';

abstract interface class ReservaRepo {
  /// Catálogo para la pantalla: especialidades (nombre + requierePase) y
  /// consultorios (id + nombre de presentación). HTTP (fase lógica):
  /// GET /api/especialidades + GET /api/consultorios; mock: semilla de turnos.js.
  Future<CatalogoReserva> cargarCatalogo();

  /// Turnos de la agenda visibles para el paciente (solo HABILITADO).
  /// HTTP: iteración de consultorios `GET /api/turnos?consultorioId=` con
  /// `pagina/tamano/orden` (ver brief); mock: seed demo.
  Future<List<TurnoReservable>> listarTurnosHabilitados();

  /// Horarios de un turno: fechas (horizonte de 28 días), franjas divididas
  /// por `capacidadMaxima` entre horaInicio y horaFin (excluye fin), horas
  /// pasadas y franjas de hoy a menos de 15 min (RN-06) excluidas, fechas de
  /// suspensión excluidas y ocupadas por reservas removidas. El mock replica
  /// turnos.js; con HTTP el mismo algoritmo sirve de regla de presentación y
  /// la validación fina SIEMPRE la hace el backend (409/404 del POST).
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno);

  /// POST /api/reservas con {turnoId, fecha} — SIN hora: el backend impone
  /// horaInicio y asigna numeroEnTurno. Devuelve el `Reserva` del 201
  /// (ReservaDTO). Jamás silencia errores: propaga `ApiError`.
  Future<Reserva> confirmarReserva(
      {required int turnoId, required DateTime fecha});

  /// Datos del paciente para el ticket; provisorio hasta que exista sesión
  /// real (CU 1.1). Demo en la fase visual; HTTP devuelve null por ahora.
  Future<DatosPacienteReserva?> datosDelPaciente();
}
