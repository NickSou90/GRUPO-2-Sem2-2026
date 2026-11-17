// Fuente de datos de la reserva del paciente — CU 2.2. La FASE VISUAL la
// implementa con ReservaRepoMock; la FASE DE LÓGICA agrega ReservaRepoHttp
// con ApiClient sin modificar pantallas/VMs (solo la interface se adapta al
// contrato congelado con P3/P4, plan §6). Contrato real: POST /api/reservas
// con {turnoId, fecha, hora} → 201 ReservaDTO (la hora la eligió el
// paciente, D-5; el backend valida grilla + ocupación + cupo y asigna
// numeroEnTurno). Los errores ApiError SE PROPAGAN siempre tal como salen
// del repo (ErrorConflicto 409, ErrorNoEncontrado 404, ErrorSesion 401/403,
// ...): la UI hace `on ApiError catch` y muestra `mensajeDeBackend` tal
// cual (RNF-09).
//
// Interfaz ÚNICA post-consolidación (plan Móvil 4 §2.1): las 5 firmas
// congeladas D-5 de la web + la lectura del paciente que el portal móvil
// necesita (ningún `obtener/listar` de reservas existía en la web).
import '../../domain/models/catalogo_reserva.dart';
import '../../domain/models/disponibilidad.dart';
import '../../domain/models/filtro_historial.dart';
import '../../domain/models/reserva.dart';

abstract interface class ReservaRepo {
  /// Catálogo para la pantalla: especialidades (nombre + requierePase) y
  /// consultorios (id + nombre de presentación). HTTP (fase lógica):
  /// GET /api/especialidades + GET /api/consultorios; mock: semilla de turnos.js.
  Future<CatalogoReserva> cargarCatalogo();

  /// Turnos de la agenda visibles para el paciente (solo HABILITADO).
  /// HTTP: `GET /api/turnos/habilitados` (un solo listado, filtrado por el
  /// server); mock: seed demo.
  Future<List<TurnoReservable>> listarTurnosHabilitados();

  /// Agenda fina de un LOTE de turnos en una sola lectura: `turno.id` →
  /// días con horarios (HTTP: `GET /api/turnos/agenda`, ventana inclusiva
  /// [desde, hasta], por defecto hoy y los 27 días siguientes). Día con
  /// todos sus horarios reservados llega como `DiaDisponible` COMPLETO (sin
  /// grupos, `total == 0`; misma presentación que [horariosDeTurno]).
  /// Un turno suspendido/inexistente no es error: queda con lista vacía.
  Future<Map<int, List<DiaDisponible>>> agendasDeTurnos(
    List<TurnoReservable> turnos, {
    DateTime? desde,
    DateTime? hasta,
  });

  /// Horarios de un turno: fechas (horizonte de 28 días), franjas divididas
  /// por `capacidadMaxima` entre horaInicio y horaFin (excluye fin), horas
  /// pasadas y franjas de hoy a menos de 15 min (RN-06) excluidas, fechas de
  /// suspensión excluidas y ocupadas por reservas removidas. El mock replica
  /// turnos.js; con HTTP el mismo algoritmo sirve de regla de presentación y
  /// la validación fina SIEMPRE la hace el backend (409/404 del POST).
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno);

  /// POST /api/reservas con {turnoId, fecha, hora} — la hora la eligió el
  /// paciente (D-5, congelada con P3/P4): viaja 'HH:mm:ss' y el backend
  /// valida grilla + ocupación + cupo y asigna numeroEnTurno. Devuelve el
  /// `Reserva` del 201 (ReservaDTO). Jamás silencia errores: propaga `ApiError`.
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora, // 'HH:mm:ss' — venir de HorarioDisponible.horaTransporte
  });

  /// Datos del paciente para el ticket; provisorio hasta que exista sesión
  /// real (CU 1.1). Demo en la fase visual; HTTP devuelve null por ahora.
  Future<DatosPacienteReserva?> datosDelPaciente();

  /// Lectura del paciente (shape web Reserva). En el modo HTTP real la
  /// sesión resuelve el paciente; el parámetro queda para el modo demo.
  ///
  /// Contrato real: GET /api/reservas (RF-10 — historial del paciente
  /// autenticado: próximas y pasadas, recientes primero por defecto). En el
  /// mock replica ese comportamiento sobre las semillas demo (próximas
  /// MS-74921/MS-74922 + pasadas demo) y lo confirmado en vivo; la
  /// presentación separa próximas/pasadas por fecha+estado.
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId);

  /// RF-10 con búsqueda: GET /api/reservas con los filtros del §5.1. Devuelve
  /// el historial COMPLETO (próximas y pasadas) ya filtrado y ordenado POR EL
  /// SERVIDOR/mock — la segmentación por fecha+estado sigue siendo de
  /// presentación (regla M1.4 del plan móvil 4). Jamás silencia `ApiError`.
  Future<List<Reserva>> historialReservasPaciente(
    String pacienteId, {
    FiltroHistorialReservas? filtros,
  });

  /// RF-09: `DELETE /api/reservas/{id}` — 204 sin cuerpo (sin body).
  /// El backend resuelve el paciente por token (RN-08); [pacienteId] queda
  /// por simetría con el resto de la interface (el demo/mock lo usa).
  Future<void> cancelarReserva(String pacienteId, {required int reservaId});
}
