// ignore_for_file: constant_identifier_names
//
// Los enums de transporte usan MAYÚSCULAS porque envían nombres EXACTOS del
// backend (DiaSemana, EstadoTurno, TipoSuspension, EstadoReserva) — contrato.
// Contrato de fuente de datos de turnos — interface CONGELADA CU 4.1/4.2.
//
// `lib/data/repositories/` — patrón mock-ups: las vistas NO hacen HTTP;
// ViewModel → TurnoRepo → ApiClient. CU 4.1 aporta la implementación HTTP
// (`turno_repo_http.dart`); CU 4.2 la demo (`turno_repo_mock.dart`, patrón
// `turnos.js` + RN-11). Ambas implementan ESTA interface sin modificarla.
//
// Errores: los métodos propagan `ApiError` (sealed, ya tipado) — la UI hace
// `on ApiError catch` y muestra `mensajeDeBackend` (RNF-09, español).

import '../../domain/models/preview_suspension.dart';
import '../../domain/models/turno.dart';

abstract interface class TurnoRepo {
  /// `GET /api/turnos` — listado de soporte del CU 4.1/4.2 (lectura).
  /// Filtros contractuales + paginación `?page=&size=&sort=` (D-006 cerrada).
  Future<List<Turno>> listarTurnos({
    int? consultorioId,
    int? especialidadId,
    EstadoTurno? estado,
    int? page,
    int? size,
  });

  /// `GET /api/turnos/mios` — listado del médico autenticado, filtrable por
  /// cantidad de reservas no canceladas.
  Future<List<Turno>> listarMisTurnos({
    int? minimoReservas,
    int? maximoReservas,
  });

  /// Lista los turnos suspendidos temporalmente en todos los consultorios
  /// disponibles para el funcionario.
  Future<List<Turno>> listarTurnosSuspendidosTemporales();

  /// Lista todos los turnos de un consultorio (incluidos estados suspendidos).
  Future<List<Turno>> listarTurnosDeConsultorio(int consultorioId);

  /// `GET /api/turnos/todos` — listado general del funcionario (todos los
  /// consultorios en un solo pedido), opcionalmente de un [estado].
  Future<List<Turno>> listarTodosLosTurnos({EstadoTurno? estado});

  /// `obtenerDatosFormularioAlta()` — paso 1–2 de CU 4.1 (una sola llamada).
  /// ⚠ Ruta REST a congelar con P3; mientras tanto la impl HTTP usa el plan B
  /// (catálogos de P2) y la impl mock devuelve datos demo (patrón `turnos.js`).
  Future<DatosFormularioAlta> obtenerDatosFormularioAlta();

  /// `POST /api/turnos` — alta de turno, `201` → `TurnoDTO` (HABILITADO).
  /// SIN `capacidadMaxima` en el body: el cupo lo calcula el server (D-1);
  /// el cliente no lo persiste.
  Future<Turno> crearTurno({
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
    required int medicoId,
    required int especialidadId,
    required int consultorioId,
  });

  /// `POST /api/turnos/{id}/suspension/previsualizar` — paso 4–5 de CU 4.2.
  /// ATENCIÓN: body JSON ESCALAR (`"TEMPORAL"` / `"PERMANENTE"`, no un objeto).
  Future<PreviewSuspension> previsualizarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
  });

  /// `POST /api/turnos/{id}/suspension/confirmar` — paso 6–7 de CU 4.2.
  /// SIEMPRE envía la `fechaEntradaEnVigor` y la `huellaReservasConfirmadas`
  /// que mostró el preview (`SuspenderTurnoRequest`: backend rechaza con 400
  /// si la huella no coincide); jamás una fecha recalculada por el cliente.
  Future<Turno> confirmarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
    required String fechaEnVigorConfirmada,
    required String huellaReservasConfirmadas,
  });

  /// `POST /api/turnos/{id}/habilitacion` — re-habilita con día/franja
  /// (`ModificacionTurnoRequest`). `409` si el cambio de franja entra en
  /// conflicto (RN-03): se propaga `ErrorConflicto`.
  Future<Turno> habilitarTurno({
    required int turnoId,
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
  });
}
