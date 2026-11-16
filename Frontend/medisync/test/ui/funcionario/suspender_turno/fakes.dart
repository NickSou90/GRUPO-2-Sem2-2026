// Fake de `TurnoRepo` para los widget tests del CU 4.2 «Suspender turno».
//
// A diferencia de `TurnoRepoMock` (demo completo con la RN-11 simulada), este
// fake existe para que los tests SCRIPTEN las respuestas: registra contadores
// de llamadas y los argumentos de la última llamada a cada método, devuelve
// un preview CONFIGURABLE (fecha de entrada en vigor y reservas afectadas
// conocidas, para congelar los textos esperados) y lanza los `ApiError`
// tipados que se le encolen (escenarios 200/409/404 del brief).
//
// La semilla replica la tabla del plan §6 M2 con estados mezclados (Méndez
// suspendida temporal, Silva permanentemente) para que el listado renderice
// los 3 badges; los catálogos son los mismos del mock para que el view model
// resuelva médico/especialidad/consultorio por ID.

import 'package:medisync/data/repositories/turno_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/preview_suspension.dart';
import 'package:medisync/domain/models/turno.dart';

/// Semilla de turnos del fake: la tabla del plan §6 M2 con la Dra. Laura
/// Méndez (2) `SUSPENDIDO_TEMPORAL` y el Dr. Andrés Silva (6)
/// `SUSPENDIDO_PERMANENTE`; el resto `HABILITADO`.
List<Turno> semillaTurnosFake() => const [
  Turno(
    id: 1,
    diaSemana: DiaSemana.MIERCOLES,
    horaInicio: '09:00:00',
    horaFin: '12:00:00',
    medicoId: 1,
    especialidadId: 1,
    consultorioId: 3,
    capacidadMaxima: 12,
    estado: EstadoTurno.HABILITADO,
  ),
  Turno(
    id: 2,
    diaSemana: DiaSemana.JUEVES,
    horaInicio: '14:00:00',
    horaFin: '18:00:00',
    medicoId: 5,
    especialidadId: 3,
    consultorioId: 5,
    capacidadMaxima: 16,
    estado: EstadoTurno.SUSPENDIDO_TEMPORAL,
  ),
  Turno(
    id: 3,
    diaSemana: DiaSemana.VIERNES,
    horaInicio: '09:00:00',
    horaFin: '12:00:00',
    medicoId: 3,
    especialidadId: 2,
    consultorioId: 1,
    capacidadMaxima: 12,
    estado: EstadoTurno.HABILITADO,
  ),
  Turno(
    id: 4,
    diaSemana: DiaSemana.JUEVES,
    horaInicio: '08:00:00',
    horaFin: '12:00:00',
    medicoId: 2,
    especialidadId: 1,
    consultorioId: 2,
    capacidadMaxima: 16,
    estado: EstadoTurno.HABILITADO,
  ),
  Turno(
    id: 5,
    diaSemana: DiaSemana.JUEVES,
    horaInicio: '09:00:00',
    horaFin: '12:00:00',
    medicoId: 4,
    especialidadId: 2,
    consultorioId: 1,
    capacidadMaxima: 12,
    estado: EstadoTurno.HABILITADO,
  ),
  Turno(
    id: 6,
    diaSemana: DiaSemana.VIERNES,
    horaInicio: '09:00:00',
    horaFin: '12:00:00',
    medicoId: 6,
    especialidadId: 4,
    consultorioId: 4,
    capacidadMaxima: 12,
    estado: EstadoTurno.SUSPENDIDO_PERMANENTE,
  ),
  Turno(
    id: 7,
    diaSemana: DiaSemana.JUEVES,
    horaInicio: '09:00:00',
    horaFin: '12:00:00',
    medicoId: 7,
    especialidadId: 5,
    consultorioId: 6,
    capacidadMaxima: 12,
    estado: EstadoTurno.HABILITADO,
  ),
  Turno(
    id: 8,
    diaSemana: DiaSemana.MIERCOLES,
    horaInicio: '08:00:00',
    horaFin: '12:00:00',
    medicoId: 8,
    especialidadId: 6,
    consultorioId: 5,
    capacidadMaxima: 16,
    estado: EstadoTurno.HABILITADO,
  ),
];

/// Reservas confirmadas demo que devuelve el preview por defecto (la paciente
/// del mock): dos filas para ejercitar el listado del paso 4–5.
const List<ReservaDeTurno> reservasDemo = [
  ReservaDeTurno(
    reservaId: 1,
    numeroEnTurno: 7,
    nombrePaciente: 'Romina Oliveira',
    cedulaPaciente: '4.821.934-2',
    estado: EstadoReserva.RESERVADO,
    pacienteId: 1,
  ),
  ReservaDeTurno(
    reservaId: 2,
    numeroEnTurno: 1,
    nombrePaciente: 'Romina Oliveira',
    cedulaPaciente: '4.821.934-2',
    estado: EstadoReserva.RESERVADO,
    pacienteId: 1,
  ),
];

class FakeTurnoRepo implements TurnoRepo {
  FakeTurnoRepo({List<Turno>? turnos})
    : _turnos = [...turnos ?? semillaTurnosFake()];

  /// Turnos en memoria (mutables): confirmar/habilitar APLICAN su cambio para
  /// que el refresco del listado muestre el badge actualizado, igual que el
  /// mock (así los tests verifican el refresh con el badge nuevo).
  final List<Turno> _turnos;

  // -- Contadores de llamadas (los scripts de los tests los congelan) ------

  int llamadasListarTurnos = 0;
  int llamadasObtenerDatosFormulario = 0;
  int llamadasPrevisualizar = 0;
  int llamadasConfirmar = 0;
  int llamadasHabilitar = 0;

  // -- Argumentos de la última llamada (null si nunca se llamó) ------------

  ({int turnoId, TipoSuspension tipo})? argsPrevisualizar;

  ({
    int turnoId,
    TipoSuspension tipo,
    String fechaEnVigorConfirmada,
    String huellaReservasConfirmadas,
  })?
  argsConfirmar;

  ({int turnoId, DiaSemana diaSemana, String horaInicio, String horaFin})?
  argsHabilitar;

  // -- Respuesta del preview configurable -----------------------------------

  /// Fecha de entrada en vigor del preview (conocida para congelar los
  /// textos «Entrará en vigor el 29 de octubre de 2026.» de los tests).
  String fechaEntradaEnVigor = '2026-10-29';

  /// Reservas afectadas del preview: vacías → aviso 4.1A de aplicación
  /// inmediata; con reservas → filas del paso 4–5.
  List<ReservaDeTurno> reservasAfectadas = reservasDemo;

  // -- Errores programables (colas: cada llamada saca el primero) ----------

  /// Errores que lanza `previsualizarSuspension` (uno por llamada encolada).
  final List<ApiError> erroresPrevisualizar = [];

  /// Errores que lanza `confirmarSuspension` (uno por llamada encolada).
  final List<ApiError> erroresConfirmar = [];

  /// Errores que lanza `habilitarTurno` (uno por llamada encolada).
  final List<ApiError> erroresHabilitar = [];

  // -- Catálogos coherentes con la semilla (los mismos del mock) ------------

  static const List<Referencia> _especialidades = [
    Referencia(id: 1, texto: 'Terapia'),
    Referencia(id: 2, texto: 'Pediatría'),
    Referencia(id: 3, texto: 'Oftalmología'),
    Referencia(id: 4, texto: 'Psiquiatría'),
    Referencia(id: 5, texto: 'Psicología'),
    Referencia(id: 6, texto: 'Urología'),
  ];

  static const List<Referencia> _consultorios = [
    Referencia(id: 1, texto: 'Consultorio 1'),
    Referencia(id: 2, texto: 'Consultorio 2'),
    Referencia(id: 3, texto: 'Consultorio 3'),
    Referencia(id: 4, texto: 'Consultorio 4'),
    Referencia(id: 5, texto: 'Consultorio 5'),
    Referencia(id: 6, texto: 'Consultorio 6'),
  ];

  static const List<Referencia> _medicos = [
    Referencia(id: 1, texto: 'Dr. Orlando Fernández', especialidadId: 1),
    Referencia(id: 2, texto: 'Dr. Felipe Benítez', especialidadId: 1),
    Referencia(id: 3, texto: 'Dra. María Ortega', especialidadId: 2),
    Referencia(id: 4, texto: 'Dr. Enrique Ramírez', especialidadId: 2),
    Referencia(id: 5, texto: 'Dra. Laura Méndez', especialidadId: 3),
    Referencia(id: 6, texto: 'Dr. Andrés Silva', especialidadId: 4),
    Referencia(id: 7, texto: 'Dra. Sofía Castro', especialidadId: 5),
    Referencia(id: 8, texto: 'Dr. Gonzalo Morales', especialidadId: 6),
  ];

  @override
  Future<List<Turno>> listarTurnos({
    int? consultorioId,
    int? especialidadId,
    EstadoTurno? estado,
    int? page,
    int? size,
  }) async {
    llamadasListarTurnos++;
    // Filtra por igualdad (el view model del 4.2 nunca pide filtros
    // server-side; `page`/`size` no se usan en estos tests).
    return _turnos.where((turno) {
      if (consultorioId != null && turno.consultorioId != consultorioId) {
        return false;
      }
      if (especialidadId != null && turno.especialidadId != especialidadId) {
        return false;
      }
      if (estado != null && turno.estado != estado) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<List<Turno>> listarMisTurnos({
    int? minimoReservas,
    int? maximoReservas,
  }) async => _turnos.where((turno) {
    final reservas = turno.cantidadReservas ?? 0;
    return (minimoReservas == null || reservas >= minimoReservas) &&
        (maximoReservas == null || reservas <= maximoReservas);
  }).toList();

  @override
  Future<List<Turno>> listarTurnosSuspendidosTemporales() async => _turnos
      .where((turno) => turno.estado == EstadoTurno.SUSPENDIDO_TEMPORAL)
      .toList();

  @override
  Future<List<Turno>> listarTurnosDeConsultorio(int consultorioId) async {
    llamadasListarTurnos++;
    return _turnos
        .where((turno) => turno.consultorioId == consultorioId)
        .toList();
  }

  /// Listado general: el que usa la pantalla (un pedido por carga).
  @override
  Future<List<Turno>> listarTodosLosTurnos({EstadoTurno? estado}) async {
    llamadasListarTurnos++;
    return _turnos
        .where((turno) => estado == null || turno.estado == estado)
        .toList();
  }

  @override
  Future<DatosFormularioAlta> obtenerDatosFormularioAlta() async {
    llamadasObtenerDatosFormulario++;
    return const DatosFormularioAlta(
      especialidades: _especialidades,
      consultorios: _consultorios,
      medicos: _medicos,
    );
  }

  @override
  Future<Turno> crearTurno({
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
    required int medicoId,
    required int especialidadId,
    required int consultorioId,
    int capacidadMaxima = 12,
  }) => throw UnimplementedError('El CU 4.2 no da de alta turnos.');

  @override
  Future<PreviewSuspension> previsualizarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
  }) async {
    llamadasPrevisualizar++;
    argsPrevisualizar = (turnoId: turnoId, tipo: tipo);
    if (erroresPrevisualizar.isNotEmpty) {
      throw erroresPrevisualizar.removeAt(0);
    }
    // El preview devuelve el turno pedido, el tipo ELEGIDO (para ver el radio
    // en los argumentos capturados) y la fecha/reservas/huella configuradas
    // (huella sintética, la misma receta que el demo).
    return PreviewSuspension(
      turno: _turnos.firstWhere((turno) => turno.id == turnoId),
      tipo: tipo,
      fechaEntradaEnVigor: fechaEntradaEnVigor,
      reservasAfectadas: List.of(reservasAfectadas),
      huellaReservasConfirmadas:
          'huella-demo-${reservasAfectadas.length}-$fechaEntradaEnVigor',
    );
  }

  @override
  Future<Turno> confirmarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
    required String fechaEnVigorConfirmada,
    required String huellaReservasConfirmadas,
  }) async {
    llamadasConfirmar++;
    argsConfirmar = (
      turnoId: turnoId,
      tipo: tipo,
      fechaEnVigorConfirmada: fechaEnVigorConfirmada,
      huellaReservasConfirmadas: huellaReservasConfirmadas,
    );
    if (erroresConfirmar.isNotEmpty) {
      throw erroresConfirmar.removeAt(0);
    }
    // Aplica la suspensión en memoria: el refresco del listado la muestra.
    return _actualizar(
      turnoId,
      estado: tipo == TipoSuspension.TEMPORAL
          ? EstadoTurno.SUSPENDIDO_TEMPORAL
          : EstadoTurno.SUSPENDIDO_PERMANENTE,
    );
  }

  @override
  Future<Turno> habilitarTurno({
    required int turnoId,
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
  }) async {
    llamadasHabilitar++;
    argsHabilitar = (
      turnoId: turnoId,
      diaSemana: diaSemana,
      horaInicio: horaInicio,
      horaFin: horaFin,
    );
    if (erroresHabilitar.isNotEmpty) {
      throw erroresHabilitar.removeAt(0);
    }
    // Habilita en memoria con el día/franja recibidos (200 del contrato).
    return _actualizar(
      turnoId,
      diaSemana: diaSemana,
      horaInicio: horaInicio,
      horaFin: horaFin,
      estado: EstadoTurno.HABILITADO,
    );
  }

  /// Reemplaza el turno [turnoId] en memoria con los overrides recibidos.
  Turno _actualizar(
    int turnoId, {
    DiaSemana? diaSemana,
    String? horaInicio,
    String? horaFin,
    EstadoTurno? estado,
  }) {
    final indice = _turnos.indexWhere((turno) => turno.id == turnoId);
    final actual = _turnos[indice];
    final actualizado = Turno(
      id: actual.id,
      diaSemana: diaSemana ?? actual.diaSemana,
      horaInicio: horaInicio ?? actual.horaInicio,
      horaFin: horaFin ?? actual.horaFin,
      medicoId: actual.medicoId,
      especialidadId: actual.especialidadId,
      consultorioId: actual.consultorioId,
      capacidadMaxima: actual.capacidadMaxima,
      estado: estado ?? actual.estado,
    );
    _turnos[indice] = actualizado;
    return actualizado;
  }
}
