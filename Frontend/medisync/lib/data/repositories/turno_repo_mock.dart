// Implementación demo de `TurnoRepo` — datos del mock-up `turnos.js` con la
// RN-11 simulada (réplica de `calcularSuspensionTurno` del JS, método
// privado `_calcularSuspensionTurno` acá).
//
// Estado SOLO en memoria: listas mutables locales (el JS persiste en
// `localStorage`; acá no se persiste nada y cada instancia arranca con la
// semilla de 8 turnos y 2 reservas generada al construir, para que las
// reservas demo no venzan). La fecha válida de verdad la calcula y valida
// el BACKEND; este mock replica la RN-11 únicamente para el demo.
//
// Zona horaria: sin dependencias de `timezone` (no se toca `pubspec.yaml`);
// se trabaja con `DateTime` local tratándolo como `America/Montevideo`
// (igual que el JS usa esa zona para formatear).
//
// Errores: mismos `ApiError` tipados que transportaría el repo HTTP, con
// los mensajes literales del mock (los tests los congelan como contrato).
//
// ⚠ El constructor se usa SIN argumentos (`TurnoRepoMock()` activa el
// demo); `ahora` es un reloj inyectable que existe solo para que los tests
// fijen el instante del que depende la RN-11.

import '../../domain/models/preview_suspension.dart';
import '../../domain/models/turno.dart';
import '../services/api_error.dart';
import 'turno_repo.dart';

class TurnoRepoMock implements TurnoRepo {
  /// Reloj del demo: `DateTime.now` local tratado como America/Montevideo.
  final DateTime Function() _ahora;

  /// Semilla de turnos (equivalente del seed de `turnos.js`); mutable para
  /// reflejar suspensiones, habilitaciones y altas del demo.
  final List<Turno> _turnos = [];

  /// Reservas demo con la fecha/hora INTERNA (el contrato `ReservaDeTurnoDTO`
  /// no la viaja — divergencia §7.2 del plan); solo la usa la RN-11 simulada.
  final List<_ReservaDemo> _reservas = [];

  /// Suspensiones aplicadas por turnoId: `tipo` + `fechaSuspension` (fecha de
  /// entrada en vigor confirmada). ⚠ El listado NO la consume porque el
  /// contrato `TurnoDTO` no la trae (divergencias §7.1/§7.4 del plan): el
  /// mock la guarda por fidelidad con `turno.suspension` del JS.
  final Map<int, _SuspensionDemo> _suspensiones = {};

  /// Último preview guardado (pasos 4–5 del CU): la confirmación lo exige
  /// del MISMO turno y compara la fecha contra la recalculada AHORA
  /// (control optimista de `suspenderTurno` del JS).
  PreviewSuspension? _previewPendiente;

  /// Próximo id secuencial del alta en memoria (la semilla ocupa 1..8).
  int _siguienteId = 9;

  /// Catálogos coherentes con la semilla: los IDs de los turnos se cruzan
  /// con estas referencias (médico/especialidad/consultorio por ID).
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

  TurnoRepoMock({DateTime Function()? ahora}) : _ahora = ahora ?? DateTime.now {
    _cargarSemilla();
  }

  /// Semilla de `turnos.js`: 8 turnos (todos `HABILITADO`, sin suspensión
  /// interna) y 2 reservas confirmadas del turno 1 de la paciente demo.
  void _cargarSemilla() {
    _turnos.addAll([
      const Turno(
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
      const Turno(
        id: 2,
        diaSemana: DiaSemana.JUEVES,
        horaInicio: '14:00:00',
        horaFin: '18:00:00',
        medicoId: 5,
        especialidadId: 3,
        consultorioId: 5,
        capacidadMaxima: 16,
        estado: EstadoTurno.HABILITADO,
      ),
      const Turno(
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
      const Turno(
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
      const Turno(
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
      const Turno(
        id: 6,
        diaSemana: DiaSemana.VIERNES,
        horaInicio: '09:00:00',
        horaFin: '12:00:00',
        medicoId: 6,
        especialidadId: 4,
        consultorioId: 4,
        capacidadMaxima: 12,
        estado: EstadoTurno.HABILITADO,
      ),
      const Turno(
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
      const Turno(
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
    ]);

    // Reservas demo (solo turno 1), generadas al construir para que no
    // venzan (misma técnica que `obtenerReservasTurno` del JS): la próxima
    // ocurrencia del MIERCOLES a las 10:30 y esa misma fecha +7 días a las
    // 09:00 — ambas `RESERVADO` («confirmadas» en el vocabulario del mock).
    final fechaReserva1 = _proximaOcurrencia(DiaSemana.MIERCOLES, '10:30');
    _reservas.addAll([
      _ReservaDemo(
        reservaId: 1,
        turnoId: 1,
        numeroEnTurno: 7,
        fechaHora: fechaReserva1,
        nombrePaciente: 'Romina Oliveira',
        cedulaPaciente: '4.821.934-2',
        estado: EstadoReserva.RESERVADO,
        pacienteId: 1,
      ),
      _ReservaDemo(
        reservaId: 2,
        turnoId: 1,
        numeroEnTurno: 1,
        fechaHora: _conHora(_sumarDias(_soloFecha(fechaReserva1), 7), '09:00'),
        nombrePaciente: 'Romina Oliveira',
        cedulaPaciente: '4.821.934-2',
        estado: EstadoReserva.RESERVADO,
        pacienteId: 1,
      ),
    ]);
  }

  @override
  Future<DatosFormularioAlta> obtenerDatosFormularioAlta() async {
    return DatosFormularioAlta(
      especialidades: _especialidades,
      consultorios: _consultorios,
      medicos: _medicos,
    );
  }

  @override
  Future<List<Turno>> listarTurnos({
    int? consultorioId,
    int? especialidadId,
    EstadoTurno? estado,
    int? page,
    int? size,
  }) async {
    var resultado = _turnos.where((turno) {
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

    // Paginación demo: `sublist` desde `page * size`, tamaño `size`. La
    // búsqueda textual «médico o especialidad» NO va acá: la hace la vista
    // (en el contrato real de `GET /api/turnos` tampoco existe).
    if (size != null) {
      final desde = (page ?? 0) * size;
      if (desde >= resultado.length) {
        return const <Turno>[];
      }
      final hasta = desde + size > resultado.length
          ? resultado.length
          : desde + size;
      resultado = resultado.sublist(desde, hasta);
    }
    return resultado;
  }

  @override
  Future<List<Turno>> listarMisTurnos({
    int? minimoReservas,
    int? maximoReservas,
  }) async {
    return _turnos
        .where((turno) {
          final reservas = turno.cantidadReservas ?? 0;
          return (minimoReservas == null || reservas >= minimoReservas) &&
              (maximoReservas == null || reservas <= maximoReservas);
        })
        .toList(growable: false);
  }

  @override
  Future<List<Turno>> listarTurnosSuspendidosTemporales() async => _turnos
      .where((turno) => turno.estado == EstadoTurno.SUSPENDIDO_TEMPORAL)
      .toList(growable: false);

  @override
  Future<List<Turno>> listarTurnosDeConsultorio(int consultorioId) async =>
      listarTurnos(consultorioId: consultorioId);

  @override
  Future<List<Turno>> listarTodosLosTurnos({EstadoTurno? estado}) async =>
      _turnos
          .where((turno) => estado == null || turno.estado == estado)
          .toList(growable: false);

  @override
  Future<Turno> crearTurno({
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
    required int medicoId,
    required int especialidadId,
    required int consultorioId,
    int capacidadMaxima = 12,
  }) async {
    // Validación mínima del demo (espejo de `altaTurno` del JS): médico de
    // la semilla, fin posterior al inicio y capacidad 1..100. ⚠ Duplicados
    // / solapamientos (RN-03): el JS NO los comprueba («No se comprueban
    // solapamientos en este mockup») y acá tampoco — el backend real sí.
    final medicoExiste = _medicos.any((medico) => medico.id == medicoId);
    final franjaValida = _minutosDe(horaFin) > _minutosDe(horaInicio);
    final capacidadValida = capacidadMaxima >= 1 && capacidadMaxima <= 100;
    if (!medicoExiste || !franjaValida || !capacidadValida) {
      throw ErrorDatosInvalidos(
        'Complete los campos, indique un horario de fin posterior al inicio y '
        'entre 1 y 100 números.',
      );
    }

    final turno = Turno(
      id: _siguienteId++,
      diaSemana: diaSemana,
      horaInicio: horaInicio,
      horaFin: horaFin,
      medicoId: medicoId,
      especialidadId: especialidadId,
      consultorioId: consultorioId,
      capacidadMaxima: capacidadMaxima,
      estado: EstadoTurno.HABILITADO,
    );
    _turnos.add(turno);
    return turno;
  }

  @override
  Future<PreviewSuspension> previsualizarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
  }) async {
    final preview = _calcularSuspensionTurno(turnoId, tipo);
    // Se guarda internamente para el paso final: la confirmación exige un
    // preview previo del MISMO turno (control optimista del JS).
    _previewPendiente = preview;
    return preview;
  }

  @override
  Future<Turno> confirmarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
    required String fechaEnVigorConfirmada,
    required String huellaReservasConfirmadas,
  }) async {
    // `huellaReservasConfirmadas` viaja en `SuspenderTurnoRequest` al backend
    // (TurnoService la exige: 400 si no coincide). El demo no produce huellas
    // (las genera el backend real a partir de las reservas pendientes), así
    // que se recibe sin validar; la protección equivalente del mock es el
    // control optimista de la fecha que sigue.
    // Control optimista de `suspenderTurno` (JS): se recalcula AHORA y se
    // compara contra la fecha confirmada (la del preview mostrado). El
    // recálculo puede lanzar 404/400 igual que el preview.
    final calculo = _calcularSuspensionTurno(turnoId, tipo);

    final preview = _previewPendiente;
    final hayPreviewDelTurno = preview != null && preview.turno.id == turnoId;
    if (!hayPreviewDelTurno ||
        calculo.fechaEntradaEnVigor != fechaEnVigorConfirmada) {
      throw ErrorDatosInvalidos(
        'Las reservas cambiaron. Revisa nuevamente la fecha de vigencia antes '
        'de confirmar.',
      );
    }

    final nuevoEstado = tipo == TipoSuspension.TEMPORAL
        ? EstadoTurno.SUSPENDIDO_TEMPORAL
        : EstadoTurno.SUSPENDIDO_PERMANENTE;
    final suspendido = Turno(
      id: calculo.turno.id,
      diaSemana: calculo.turno.diaSemana,
      horaInicio: calculo.turno.horaInicio,
      horaFin: calculo.turno.horaFin,
      medicoId: calculo.turno.medicoId,
      especialidadId: calculo.turno.especialidadId,
      consultorioId: calculo.turno.consultorioId,
      capacidadMaxima: calculo.turno.capacidadMaxima,
      estado: nuevoEstado,
    );
    _reemplazarTurno(suspendido);
    // `fechaSuspension` interna del mock (= entrada en vigor confirmada):
    // el listado NO la consume porque el contrato `TurnoDTO` no la trae.
    _suspensiones[turnoId] = _SuspensionDemo(
      tipo: tipo,
      fechaSuspension: calculo.fechaEntradaEnVigor,
    );
    _previewPendiente = null; // consumido por la confirmación exitosa
    return suspendido;
  }

  @override
  Future<Turno> habilitarTurno({
    required int turnoId,
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
  }) async {
    final turno = _buscarTurno(turnoId);
    if (turno == null) {
      throw ErrorNoEncontrado('No se encontró el turno.');
    }
    if (_suspensiones[turnoId] == null) {
      throw ErrorDatosInvalidos('El turno no está suspendido.');
    }

    // `ModificacionTurnoRequest`: día/franja recibidos, el resto igual y
    // estado `HABILITADO` (las horas se guardan tal como se reciben).
    final habilitado = Turno(
      id: turno.id,
      diaSemana: diaSemana,
      horaInicio: horaInicio,
      horaFin: horaFin,
      medicoId: turno.medicoId,
      especialidadId: turno.especialidadId,
      consultorioId: turno.consultorioId,
      capacidadMaxima: turno.capacidadMaxima,
      estado: EstadoTurno.HABILITADO,
    );
    _reemplazarTurno(habilitado);
    _suspensiones.remove(turnoId);
    return habilitado;
  }

  /// RN-11 simulada — réplica de `calcularSuspensionTurno` del JS (pasos 4–5
  /// del CU): las reservas confirmadas futuras se mantienen y la suspensión
  /// entra en vigor el día siguiente a la ÚLTIMA, u HOY si no hay (paso 4.1A,
  /// aplicación inmediata).
  PreviewSuspension _calcularSuspensionTurno(int turnoId, TipoSuspension tipo) {
    // 1. Turno inexistente → 404 con el mensaje del mock.
    final turno = _buscarTurno(turnoId);
    if (turno == null) {
      throw ErrorNoEncontrado('No se encontró el turno.');
    }

    // 2. Tipo inválido → 400 con el mensaje del mock. En Dart el enum ya
    //    tipa el valor (el JS recibe un string crudo); el control se replica
    //    por fidelidad del demo.
    if (tipo != TipoSuspension.TEMPORAL && tipo != TipoSuspension.PERMANENTE) {
      throw ErrorDatosInvalidos('Selecciona el tipo de suspensión.');
    }

    // 3. Ya suspendido y vigente/programado → 400 con el mensaje del mock.
    //    El demo no guarda `hasta` (divergencia §7.1: el contrato no la
    //    tiene), así que toda suspensión sigue vigente hasta habilitar
    //    (equivalente al JS con `hasta == null`).
    if (_suspensiones[turnoId] != null) {
      throw ErrorDatosInvalidos(
        'Este turno ya tiene una suspensión vigente o programada.',
      );
    }

    // 4. Reservas afectadas: del turno, `RESERVADO`, con fecha-hora
    //    posterior o igual a AHORA (incluye las de HOY más tarde), orden
    //    ASCENDENTE por fecha.
    final ahora = _ahora();
    final reservas = _reservas
        .where(
          (reserva) =>
              reserva.turnoId == turnoId &&
              reserva.estado == EstadoReserva.RESERVADO &&
              !reserva.fechaHora.isBefore(ahora),
        )
        .toList();
    reservas.sort((a, b) => a.fechaHora.compareTo(b.fechaHora));

    // 5. Fecha de entrada en vigor: día siguiente a la última reserva; HOY
    //    si no hay reservas (aplicación inmediata).
    final fechaEnVigor = reservas.isEmpty
        ? _hoy()
        : _sumarDias(_soloFecha(reservas.last.fechaHora), 1);

    // 6. Preview con formato `yyyy-MM-dd` (LocalDate del contrato) y la
    //    huella que la confirmación DEBE reenviar (`SuspenderTurnoRequest`):
    //    el demo produce una marca sintética determinista — cambia si el
    //    recálculo cambia la cantidad de reservas o la fecha (como el
    //    SHA-256 del backend, que rechazaría confirmaciones desactualizadas).
    return PreviewSuspension(
      turno: turno,
      tipo: tipo,
      fechaEntradaEnVigor: _formatoFecha(fechaEnVigor),
      reservasAfectadas: reservas.map(_aReservaDeTurno).toList(),
      huellaReservasConfirmadas:
          'huella-demo-${reservas.length}-${_formatoFecha(fechaEnVigor)}',
    );
  }

  Turno? _buscarTurno(int turnoId) {
    for (final turno in _turnos) {
      if (turno.id == turnoId) {
        return turno;
      }
    }
    return null;
  }

  void _reemplazarTurno(Turno actualizado) {
    final indice = _turnos.indexWhere((turno) => turno.id == actualizado.id);
    if (indice >= 0) {
      _turnos[indice] = actualizado;
    }
  }

  ReservaDeTurno _aReservaDeTurno(_ReservaDemo reserva) {
    return ReservaDeTurno(
      reservaId: reserva.reservaId,
      numeroEnTurno: reserva.numeroEnTurno,
      nombrePaciente: reserva.nombrePaciente,
      cedulaPaciente: reserva.cedulaPaciente,
      estado: reserva.estado,
      pacienteId: reserva.pacienteId,
    );
  }

  /// Fecha (sin hora) de [cuando] — el demo trata la hora local como
  /// America/Montevideo (sin dependencias de timezone).
  DateTime _soloFecha(DateTime cuando) =>
      DateTime(cuando.year, cuando.month, cuando.day);

  /// HOY en la zona del demo (helper de la RN-11).
  DateTime _hoy() => _soloFecha(_ahora());

  /// Suma [dias] a una fecha sin hora (DateTime normaliza el desborde de
  /// día/mes — helper de la RN-11, `_sumarDias(fecha, 1)`).
  DateTime _sumarDias(DateTime fecha, int dias) =>
      DateTime(fecha.year, fecha.month, fecha.day + dias);

  /// Fecha + hora ('HH:mm' o 'HH:mm:ss') como DateTime local del demo.
  DateTime _conHora(DateTime fecha, String hora) {
    final partes = hora.split(':');
    return DateTime(
      fecha.year,
      fecha.month,
      fecha.day,
      int.parse(partes[0]),
      int.parse(partes[1]),
    );
  }

  /// Próxima ocurrencia de [dia] a la [hora] (réplica de `proximaFechaTurno`
  /// del JS): dentro de 8 días, la primera cuyo instante sea POSTERIOR a
  /// AHORA (la de hoy más tarde cuenta; la de hoy ya pasada no).
  DateTime _proximaOcurrencia(DiaSemana dia, String hora) {
    var fecha = _hoy();
    for (var i = 0; i < 8; i++) {
      // DateTime.weekday: LUNES=1 .. DOMINGO=7 (ISO); LUNES es index 0.
      if (fecha.weekday == dia.index + 1) {
        final candidata = _conHora(fecha, hora);
        if (candidata.isAfter(_ahora())) {
          return candidata;
        }
      }
      fecha = _sumarDias(fecha, 1);
    }
    throw StateError('No quedó ocurrencia de $dia a las $hora en 8 días.');
  }

  /// Formato `yyyy-MM-dd` (`LocalDate` del contrato, America/Montevideo).
  String _formatoFecha(DateTime fecha) {
    final mes = fecha.month.toString().padLeft(2, '0');
    final dia = fecha.day.toString().padLeft(2, '0');
    return '${fecha.year}-$mes-$dia';
  }

  /// Minutos desde medianoche de una hora 'HH:mm' o 'HH:mm:ss' (comparar
  /// franjas sin depender del formato recibido).
  int _minutosDe(String hora) {
    final partes = hora.split(':');
    return int.parse(partes[0]) * 60 + int.parse(partes[1]);
  }
}

/// Reserva del demo con la fecha/hora interna que el contrato
/// `ReservaDeTurnoDTO` NO viaja (divergencia §7.2): solo la RN-11 simulada
/// la usa para decidir qué reservas se mantienen.
class _ReservaDemo {
  const _ReservaDemo({
    required this.reservaId,
    required this.turnoId,
    required this.numeroEnTurno,
    required this.fechaHora,
    required this.nombrePaciente,
    required this.cedulaPaciente,
    required this.estado,
    required this.pacienteId,
  });

  final int reservaId;
  final int turnoId;
  final int numeroEnTurno;
  final DateTime fechaHora;
  final String nombrePaciente;
  final String cedulaPaciente;
  final EstadoReserva estado;
  final int pacienteId;
}

/// Suspensión aplicada del demo (equivalente de `turno.suspension` del JS):
/// `tipo` + `fechaSuspension` (entrada en vigor confirmada — el modelo
/// backend persiste `fecha_suspension`). El listado NO la consume: el
/// contrato `TurnoDTO` no la trae (divergencia §7.4 del plan).
class _SuspensionDemo {
  const _SuspensionDemo({required this.tipo, required this.fechaSuspension});

  final TipoSuspension tipo;
  final String fechaSuspension;
}
