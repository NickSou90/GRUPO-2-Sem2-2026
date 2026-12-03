import '../../domain/logica_cancelacion.dart';
import '../../domain/models/filtro_historial.dart';
import '../../domain/models/turno.dart';
import '../../domain/models/disponibilidad.dart';
import '../../domain/models/reserva.dart';
import '../services/api_error.dart';
// El catálogo (CatalogoReserva/Referencia*) llega por el export de compat de
// `datos_demo_reserva.dart` (§M1); este import es el mismo que trae la semilla.
import 'datos_demo_reserva.dart';
import 'reserva_repo.dart';

/// Fuente de datos DEMO del CU 2.2 (fase visual): replica `obtenerHorariosReservables`
/// y `reservarOrdenTurno` de `turnos.js` + `tienePaseVigente` de `pases.js`,
/// lanzando los errores tipados como los clasificaría el `ApiClient` con los
/// mensajes EXACTOS del contrato (`BRIEF_F3_Frontend_CU2.2.md` §Shapes).
///
/// La fase de lógica agrega `ReservaRepoHttp implements ReservaRepo` sin
/// modificar esta clase ni la interface: las vistas/VMs solo conocen la
/// interface (plan §4.3 — el punto de swap es el default del constructor de
/// la vista, `ReservaRepoMock()` → `ReservaRepoHttp(...)`).
///
/// Regla de la demo: la agenda visible replica la presentación del mock-up;
/// la validación fina del POST es la del backend (mural 409/404). Por eso el
/// `confirmarReserva` demo REVALIDA la grilla de la hora (400, detail EXACTO
/// del brief), el corte RN-06, el cupo y el duplicado aunque el slot se
/// viera libre — mismo rol que el POST real. Sin validación espejo adicional
/// (la agenda demo quita los slots ocupados: «hora ya ocupada» no puede
/// ocurrir).
///
/// RE-SIEMBRA de la consolidación §2.1 (plan Móvil 4 · M1): sobre el seed de
/// `DatosDemoReserva.demo` (ya port de `turnos.js`) se conservan las
/// identidades demo del MÓVIL para que el checklist E2E no cambie:
///  · el código de reserva MS-74921 (turno-1, próximo miércoles 10:30,
///    número 7) y MS-74922 — en el mock son ids numéricos 74921/74922 y el
///    `MS-<id>` queda como formato de presentación;
///  · los PASES demo del paciente (`pases.js · PASES_INICIALES` en el móvil
///    `datos_demo_turnos.dart`): Cardiología hasta el 31/12/2026 y
///    Oftalmología hasta el 30/11/2026 (el paciente demo «pac-01» → id 1);
///  · las RESERVAS PASADAS demo (`reservasDemoPasadas` del móvil,
///    `datos_demo_reservas_pasadas.dart`): MS-74170 hace 7 días, MS-73152
///    hace 30 y MS-72980 hace 60 (relativas al reloj, idem móvil).
/// La variante `datos:` por parámetro sigue disponible para los tests; al
/// inyectarla el seed es EXACTAMENTE el dado (sin enriquecer).
class ReservaRepoMock implements ReservaRepo {
  /// [ahora] reloj inyectable (imprescindible para tests con «hoy» fijo).
  /// [datos] semilla inyectable para variantes de test (pases, suspensiones);
  /// el default es el seed demo de `datos_demo_reserva.dart`
  /// re-semillado con las identidades demo del móvil (ver doc de clase).
  ReservaRepoMock({DateTime Function()? ahora, DatosDemoReserva? datos})
      : _ahora = ahora ?? DateTime.now,
        _datos = datos ?? _seedUnificado(reloj: (ahora ?? DateTime.now)()) {
    _reservas = List<ReservaDemo>.of(_datos.reservasDemo);
    _siguienteId = _datos.idPrimeraReservaNueva;
  }

  final DateTime Function() _ahora;
  final DatosDemoReserva _datos;

  late final List<ReservaDemo> _reservas;
  late int _siguienteId;

  /// Cancelaciones de la SESIÓN demo (RF-09): el `ReservaDemo` de la semilla
  /// NO trae estado (`historialDemo` lo fija en RESERVADO), así que el estado
  /// CANCELADO lo lleva este set — al leer el historial, una reserva acá
  /// viaja como «Cancelada» y ya no es cancelable (espejo del backend).
  final Set<int> _cancelados = {};

  static const _margenVentanilla = Duration(minutes: 15); // RN-06

  /// Identidad demo del paciente (móvil `pacienteDemoId` = «pac-01»); el id
  /// numérico del seed es 1. La lectura del paciente acepta ambas formas
  /// mientras `pacienteDemoId` alimenta los VMs (invariante §2.1; RN-08).
  static const _idPacienteDemoTexto = 'pac-01';

  /// Alias del login DEMO (CU 1.1): `SesionRepoDemo` devuelve
  /// `usuarioId: 'demo-0000-0000'` y al logearse en modo demo el shell pasa
  /// ESE id a los VMs (RN-08). Es la MISMA identidad del seed (paciente
  /// «pac-01» → id 1): sin este alias el recorrido demo post-login dejaría
  /// de mostrar MS-74921 en el portal. Solo alimenta al mock — con HTTP el
  /// backend resuelve al paciente por token y este parámetro no viaja.
  static const _idPacienteDemoSesion = 'demo-0000-0000';

  /// Seed unificado: base de `turnos.js` + pases y pasadas del móvil.
  static DatosDemoReserva _seedUnificado({required DateTime reloj}) {
    final base = DatosDemoReserva.demo(ahora: () => reloj);

    /// Solo fecha (medianoche local) de «hace [dias]» — la hora del día de
    /// la franja viaja en el campo `hora` de la `ReservaDemo`.
    DateTime haceFecha(int dias) {
      final fecha = reloj.subtract(Duration(days: dias));
      return DateTime(fecha.year, fecha.month, fecha.day);
    }

    return DatosDemoReserva(
      especialidades: base.especialidades,
      consultorios: base.consultorios,
      turnos: base.turnos,
      reservasDemo: [
        ...base.reservasDemo,
        // Reservas PASADAS demo (móvil `datos_demo_reservas_pasadas.dart`,
        // ids «MS-74170»/«MS-73152»/«MS-72980» → numéricos; fechas relativas
        // al reloj, devueltas por la lectura en el mismo orden del mockup:
        // más reciente primero).
        ReservaDemo(
          id: 74170,
          turnoId: 1, // «turno-1» — Terapia
          pacienteId: base.idPaciente,
          fecha: haceFecha(7),
          hora: '10:30',
          numero: 6,
        ),
        ReservaDemo(
          id: 73152,
          turnoId: 2, // Oftalmología («turno-oftalm»)
          pacienteId: base.idPaciente,
          fecha: haceFecha(30),
          hora: '09:00',
          numero: 2,
        ),
        ReservaDemo(
          id: 72980,
          turnoId: 7, // Psicología («turno-psico»)
          pacienteId: base.idPaciente,
          fecha: haceFecha(60),
          hora: '16:30',
          numero: 3,
        ),
      ],
      // Pases demo del paciente (móvil `pasesDemo` — pases.js
      // PASES_INICIALES); Psiquiatría queda SIN pase para reproducir el 409.
      pases: [
        ...base.pases,
        PaseDemo(
          pacienteId: base.idPaciente,
          especialidadDestino: 'Cardiología',
          fechaVencimiento: DateTime(2026, 12, 31),
        ),
        PaseDemo(
          pacienteId: base.idPaciente,
          especialidadDestino: 'Oftalmología',
          fechaVencimiento: DateTime(2026, 11, 30),
        ),
      ],
      suspensiones: base.suspensiones,
      paciente: base.paciente,
      idPaciente: base.idPaciente,
      idPrimeraReservaNueva: base.idPrimeraReservaNueva,
    );
  }

  @override
  Future<CatalogoReserva> cargarCatalogo() async => _datos.catalogo;

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() async =>
      [
        for (final turno in _datos.turnos)
          if (turno.estado == EstadoTurno.HABILITADO) turno,
      ];

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() async {
    return _datos.paciente;
  }

  // ---------------------------------------------------------------------------
  // Horarios reservables — port de `obtenerHorariosReservables` (turnos.js)
  // ---------------------------------------------------------------------------

  /// Demo: la agenda del lote es la de [horariosDeTurno] de cada turno
  /// (ventana fija de 28 días; `desde`/`hasta` no aplican al mock).
  @override
  Future<Map<int, List<DiaDisponible>>> agendasDeTurnos(
    List<TurnoReservable> turnos, {
    DateTime? desde,
    DateTime? hasta,
  }) async => {
    for (final turno in turnos) turno.id: await horariosDeTurno(turno),
  };

  @override
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno) async {
    final ahora = _ahora();
    final hoy = _soloFecha(ahora);
    final limite = ahora.add(_margenVentanilla);
    final inicioMinutos = _minutosDe(turno.horaInicio);
    final finMinutos = _minutosDe(turno.horaFin);
    final capacidad = turno.capacidadMaxima;
    final desde = _datos.suspensiones[turno.id];

    final dias = <DiaDisponible>[];
    for (var i = 0; i < 28; i++) {
      // Horizonte de 28 días (plan §6.2) desde hoy.
      final fecha = hoy.add(Duration(days: i));
      if (fecha.weekday != _diaDe(turno.diaSemana)) continue;
      // Suspensión demo: fechas iguales o posteriores a `desde` descartadas.
      if (desde != null && !fecha.isBefore(desde)) continue;

      final enFecha = _reservasEn(turno.id, fecha);
      final numerosOcupados = {for (final r in enFecha) r.numero};
      final horasOcupadas = {for (final r in enFecha) r.hora};

      // Franja n: minuto de inicio = inicio + floor(n*(fin-inicio)/capacidad)
      // (turnos.js); cada franja lleva su número 1..capacidadMaxima.
      final horarios = <HorarioDisponible>[];
      var franjasVigentes = 0; // franjas no vencidas (libres u ocupadas)
      if (capacidad != null && capacidad > 0 && finMinutos > inicioMinutos) {
        for (var n = 0; n < capacidad; n++) {
          final minuto =
              inicioMinutos + (n * (finMinutos - inicioMinutos)) ~/ capacidad;
          final hora = _horaDe(minuto);
          final franja = DateTime(
            fecha.year,
            fecha.month,
            fecha.day,
            minuto ~/ 60,
            minuto % 60,
          );
          // RN-06: franjas pasadas y las de hoy a menos de 15 minutos.
          if (franja.isBefore(limite)) continue;
          franjasVigentes += 1;
          final numero = n + 1;
          // Ocupadas removidas (turnos.js: por numero o por fecha-hora).
          if (numerosOcupados.contains(numero) ||
              horasOcupadas.contains(hora)) {
            continue;
          }
          horarios.add(
            HorarioDisponible(
              turnoId: turno.id,
              fecha: fecha,
              hora: hora,
              numero: numero,
            ),
          );
        }
      }
      if (horarios.isEmpty) {
        // Franjas vigentes todas reservadas: fecha COMPLETA (calendario en
        // rojo). Sin franjas vigentes (vencidas) la fecha no se lista.
        if (franjasVigentes > 0) {
          dias.add(DiaDisponible(fecha: fecha, grupos: const [], total: 0));
        }
        continue;
      }
      dias.add(
        DiaDisponible(
          fecha: fecha,
          grupos: [
            GrupoHorarios(
              consultorio: turno.nombreConsultorio,
              consultorioId: turno.consultorioId,
              horarios: horarios,
            ),
          ],
          total: horarios.length,
        ),
      );
    }
    return dias;
  }

  // ---------------------------------------------------------------------------
  // Confirmación — pasos del CU sobre la demo (plan §6.3)
  // ---------------------------------------------------------------------------

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) async {
    final ahora = _ahora();
    final hoy = _soloFecha(ahora);
    final f = _soloFecha(fecha);

    final turno = _turnoDe(turnoId);
    // 1) Turno inexistente o fecha no aplicable → 404 con el mensaje EXACTO
    //    del contrato.
    if (turno == null ||
        f.isBefore(hoy) ||
        f.weekday != _diaDe(turno.diaSemana)) {
      throw const ErrorNoEncontrado(
        'El turno no está disponible para la fecha indicada.',
        404,
      );
    }

    final desde = _datos.suspensiones[turno.id];
    if (desde != null && !f.isBefore(desde)) {
      // Fecha suspendida → 404 (TurnoInexistenteException del backend).
      throw const ErrorNoEncontrado(
        'El turno no está disponible para la fecha indicada.',
        404,
      );
    }

    // 2) La hora elegida DEBE caer en la grilla de franjas del turno (D-2:
    //    franjas equidistantes entre horaInicio y horaFin, excluye el fin).
    //    Fuera de la grilla → 400 con el detail EXACTO del brief. Acepta
    //    ambos formatos ('HH:mm' y 'HH:mm:ss' con segundos :00, D-5).
    final horaElegida = _horaDe(_minutosDe(hora)); // normalizada a 'HH:mm'
    if (!_grillaDeTurno(turno).contains(horaElegida)) {
      throw const ErrorDatosInvalidos(
        'La hora indicada no corresponde a la grilla del turno.',
        400,
      );
    }

    final enFecha = _reservasEn(turno.id, f);
    final capacidad = turno.capacidadMaxima;
    final numero = enFecha.length + 1; // correlativo turno+fecha (D-5: el
    // backend asigna el numeroEnTurno; la hora NO la impone el turno).

    // Corte RN-06 de HOY: la franja de la hora ELEGIDA a menos de 15 minutos
    // ya no da tiempo de ventanilla → 404 con su mensaje EXACTO. (Con D-5 el
    // paciente elige la hora; la franja correlativa perdió sentido.)
    if (f.isAtSameMomentAs(hoy)) {
      final horaLimite = ahora.add(_margenVentanilla);
      final franja = DateTime(
        f.year,
        f.month,
        f.day,
        _minutosDe(horaElegida) ~/ 60,
        _minutosDe(horaElegida) % 60,
      );
      if (franja.isBefore(horaLimite)) {
        throw const ErrorNoEncontrado(
          'El turno de hoy ya no admite reservas: no queda tiempo para '
          'presentarse en ventanilla.',
          404,
        );
      }
    }

    // 3) Especialidad con requierePase sin pase demo vigente → 409 EXACTO.
    final especialidad = _especialidadDe(turno.especialidadId);
    if (especialidad != null && especialidad.requierePase) {
      final tienePase = tienePaseTipado(
        _datos.pases,
        pacienteId: _datos.idPaciente,
        especialidad: especialidad.nombre,
        ahora: ahora,
      );
      if (!tienePase) {
        throw const ErrorConflicto(
          'La especialidad requiere un pase habilitado y vigente.',
          409,
        );
      }
    }

    // 4) Duplicado paciente/turno/fecha → 409 EXACTO (una reserva activa
    //    del paciente demo por turno+fecha).
    if (enFecha.any((r) => r.pacienteId == _datos.idPaciente)) {
      throw const ErrorConflicto(
        'Ya tienes una reserva para ese turno en esa fecha.',
        409,
      );
    }

    // 5) Sin cupo en ese turno+fecha → 409 EXACTO (revalidación del POST,
    //    aunque el slot se viera «libre» en la agenda demo).
    if (capacidad != null && capacidad > 0 && enFecha.length >= capacidad) {
      throw const ErrorConflicto(
        'El turno no tiene cupos disponibles para esa fecha.',
        409,
      );
    }

    // 6) Éxito: agrega la reserva demo (id autoincremental) con la hora
    //    ELEGIDA por el paciente (D-5 — antes viajaba la franja correlativa)
    //    y devuelve el `Reserva` del 201 (el ViewModel navega con ella).
    final reserva = ReservaDemo(
      id: _siguienteId++,
      turnoId: turno.id,
      pacienteId: _datos.idPaciente,
      fecha: f,
      hora: horaElegida,
      numero: numero,
    );
    _reservas.add(reserva);
    return Reserva(
      id: reserva.id,
      turnoId: reserva.turnoId,
      fecha: reserva.fecha,
      numeroEnTurno: reserva.numero,
      estado: EstadoReserva.RESERVADO,
      medicoId: turno.medicoId,
      especialidadId: turno.especialidadId,
      pacienteId: reserva.pacienteId,
    );
  }

  // ---------------------------------------------------------------------------
  // Lectura del paciente (interfaz unificada §2.1 — GET /api/reservas RF-10)
  // ---------------------------------------------------------------------------

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) async {
    // Modo demo: el paciente es el del seed («pac-01» → id 1). Acepta la
    // identidad textual del VM móvil, el id numérico del formato web y el
    // `usuarioId` de la sesión demo del login (alias CU 1.1); otro
    // paciente → vacío (la sesión real de RN-08 reemplaza el parámetro).
    if (!_esPacienteDemo(pacienteId)) {
      return List.unmodifiable(const <Reserva>[]);
    }

    // Historial COMPLETO (próximas y pasadas, RF-10), recientes primero
    // (orden default del backend con HTTP). La presentación separa
    // próximas/pasadas por fecha+estado.
    return List.unmodifiable([
      for (final entrada in _historialDemo()) entrada.reserva,
    ]);
  }

  /// Identidad demo del paciente (móvil «pac-01» → id 1, alias de sesión
  /// `demo-0000-0000` o el id numérico del formato web): la lectura
  /// acepta todas las formas mientras `pacienteDemoId` alimenta los VMs
  /// (invariante §2.1; RN-08). Común a las dos lecturas del historial.
  bool _esPacienteDemo(String pacienteId) =>
      pacienteId == _idPacienteDemoTexto ||
      pacienteId == _idPacienteDemoSesion ||
      pacienteNumerico(pacienteId, _datos.idPaciente);

  /// Historial demo COMPLETO del paciente del seed (próximas y pasadas,
  /// RF-10), recientes primero (orden default del backend con HTTP).
  /// Construcción compartida por [obtenerReservasPaciente] e
  /// [historialReservasPaciente] — MISMO historial invariante; solo
  /// [historialReservasPaciente] aplica los filtros encima.
  ///
  /// Cada entrada lleva la fecha-HORA de la franja (`franja`): la lectura
  /// viaja con la hora incrustada en `fecha` — la presentación móvil la
  /// formatea («viernes 6 de noviembre, 10:30 h») y el `Reserva` web no
  /// trae campo de hora (el detalle la dará con HTTP; P4).
  DateTime _franjaDe(ReservaDemo r) =>
      DateTime(r.fecha.year, r.fecha.month, r.fecha.day).add(
        Duration(
          hours: _minutosDe(r.hora) ~/ 60,
          minutes: _minutosDe(r.hora) % 60,
        ),
      );

  /// `Reserva` del dominio (shape D-5) construida desde la demo, compartida
  /// por las lecturas del historial y la cancelación RF-09. El estado es el
  /// de la sesión: `_cancelados` pone CANCELADO (badge «Cancelada» y ya no
  /// cancelable), el resto queda RESERVADO.
  Reserva _reservaDe(ReservaDemo r) {
    final franja = _franjaDe(r);
    return Reserva(
      id: r.id, // «MS-<id>» — formato de presentación demo (MS-74921)
      turnoId: r.turnoId,
      fecha: franja,
      numeroEnTurno: r.numero,
      estado: _cancelados.contains(r.id)
          ? EstadoReserva.CANCELADO
          : EstadoReserva.RESERVADO,
      medicoId: _turnoDe(r.turnoId)?.medicoId,
      especialidadId: _turnoDe(r.turnoId)?.especialidadId,
      pacienteId: r.pacienteId,
    );
  }

  List<({Reserva reserva, DateTime franja})> _historialDemo() {
    final historial = <({Reserva reserva, DateTime franja})>[
      for (final r in _reservas)
        if (r.pacienteId == _datos.idPaciente)
          (
            franja: _franjaDe(r),
            reserva: _reservaDe(r),
          ),
    ]..sort((a, b) => b.franja.compareTo(a.franja)); // recientes primero
    return historial;
  }

  @override
  Future<List<Reserva>> historialReservasPaciente(
    String pacienteId, {
    FiltroHistorialReservas? filtros,
  }) async {
    // RF-10 con búsqueda (§5.2), en modo demo: MISMO acceso por identidad
    // que [obtenerReservasPaciente] y MISMO historial de base — los filtros
    // se aplican EN MEMORIA y el resultado replica lo que el backend
    // resolvería con la query §5.1 (plan §2.3: los tests lo fijan).
    if (!_esPacienteDemo(pacienteId)) {
      return List.unmodifiable(const <Reserva>[]);
    }

    // Filtrado (§5.2):
    //  · especialidad: `especialidadId` del MÉDICO de la reserva (la del
    //    turno demo); id inexistente ⇒ vacío, igual que el backend;
    //  · rango `desde`/`hasta` INCLUSIVO por PARTE-DATE de la fecha de la
    //    reserva — la hora de la franja NO filtra (§5.1);
    //  · orden: asc/desc POR FECHA; sin `orden` ⇒ recientes primero
    //    (default DESC del backend, igual que la lectura sin filtros).
    final candidatas = _historialDemo();
    final seleccionadas = <({int indice, Reserva reserva, DateTime franja})>[
      for (final (indice, entrada) in candidatas.indexed)
        if (_pasaFiltros(entrada.reserva, filtros))
          (
            indice: indice,
            reserva: entrada.reserva,
            franja: entrada.franja,
          ),
    ];

    // Orden POR FECHA, estable: Dart NO garantiza estabilidad en
    // `List.sort`, así que el empate se corta por el índice de llegada
    // (el historial demo viene recientes-primero) — determinista.
    final orden = filtros?.orden;
    seleccionadas.sort((a, b) {
      final porFecha = a.franja.compareTo(b.franja);
      if (porFecha != 0) {
        return orden == OrdenHistorial.ascendente ? porFecha : -porFecha;
      }
      return a.indice.compareTo(b.indice);
    });

    return List.unmodifiable([
      for (final seleccionada in seleccionadas) seleccionada.reserva,
    ]);
  }

  /// Reglas de filtrado RF-10 (§5.2) sobre una entrada del historial demo:
  /// especialidad del turno de la reserva (`especialidadId` del médico) y
  /// rango INCLUSIVO por parte-date de la `fecha` (la hora de la franja NO
  /// filtra). `filtros` null o vacío ⇒ pasa todo (historial completo).
  bool _pasaFiltros(Reserva reserva, FiltroHistorialReservas? filtros) {
    if (filtros == null) return true;
    final especialidad = filtros.especialidadId;
    if (especialidad != null && reserva.especialidadId != especialidad) {
      return false;
    }
    final fecha = _soloFecha(reserva.fecha);
    final desde = filtros.desde;
    if (desde != null && fecha.isBefore(_soloFecha(desde))) return false;
    final hasta = filtros.hasta;
    if (hasta != null && fecha.isAfter(_soloFecha(hasta))) return false;
    return true;
  }

  static bool pacienteNumerico(String pacienteId, int idPaciente) {
    final numero = int.tryParse(pacienteId);
    return numero == idPaciente;
  }

  // ---------------------------------------------------------------------------
  // Cancelación RF-09 — DELETE /api/reservas/{id} en modo demo. Mismo rol
  // que el POST demo: REVALIDA en espejo las reglas del backend antes de
  // marcar la fila (RN-05 de 48 h con el reloj demo; el árbitro final SIEMPRE
  // es el backend real con HTTP).
  // ---------------------------------------------------------------------------

  @override
  Future<void> cancelarReserva(
    String pacienteId, {
    required int reservaId,
  }) async {
    // 1. buscar la ReservaDemo por [reservaId]; no está (o no es del paciente
    //    demo — RN-08: con HTTP el backend resuelve al paciente por token, y
    //    una reserva ajena es 404 para él) => ErrorNoEncontrado con el detail
    //    EXACTO del backend (`reserva-inexistente`).
    ReservaDemo? demo;
    for (final r in _reservas) {
      if (r.id == reservaId) {
        demo = r;
        break;
      }
    }
    if (!_esPacienteDemo(pacienteId) ||
        demo == null ||
        demo.pacienteId != _datos.idPaciente) {
      throw const ErrorNoEncontrado('La reserva no existe.', 404);
    }

    // 2. evaluarCancelacion con SU reloj inyectable (`_ahora`); !permitida =>
    //    ErrorConflicto con la MISMA copy congelada (espejo del 409 backend).
    final evaluacion = evaluarCancelacion(_reservaDe(demo), ahora: _ahora());
    if (!evaluacion.permitida) {
      throw ErrorConflicto(evaluacion.motivo, 409);
    }

    // 3. OK: estado = EstadoReserva.CANCELADO (la fila deja de ser
    //    cancelable y el badge pasa a «Cancelada» con la consulta vigente).
    _cancelados.add(reservaId);
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  TurnoReservable? _turnoDe(int id) {
    for (final turno in _datos.turnos) {
      if (turno.id == id) return turno;
    }
    return null;
  }

  ReferenciaEspecialidad? _especialidadDe(int? id) {
    if (id == null) return null;
    for (final especialidad in _datos.especialidades) {
      if (especialidad.id == id) return especialidad;
    }
    return null;
  }

  List<ReservaDemo> _reservasEn(int turnoId, DateTime fecha) => [
        for (final reserva in _reservas)
          if (reserva.turnoId == turnoId &&
              _soloFecha(reserva.fecha) == fecha)
            reserva,
      ];

  /// Grilla de horas 'HH:mm' de las franjas del turno (D-2): franjas
  /// equidistantes en cantidad `capacidadMaxima` entre horaInicio y horaFin
  /// (excluye el fin) — el mismo cálculo de la agenda.
  static List<String> _grillaDeTurno(TurnoReservable turno) {
    final inicioMinutos = _minutosDe(turno.horaInicio);
    final finMinutos = _minutosDe(turno.horaFin);
    final capacidad = turno.capacidadMaxima;
    if (capacidad == null || capacidad <= 0 || finMinutos <= inicioMinutos) {
      return [turno.horaInicioCorta];
    }
    return [
      for (var n = 0; n < capacidad; n++)
        _horaDe(
          inicioMinutos + (n * (finMinutos - inicioMinutos)) ~/ capacidad,
        ),
    ];
  }

  static int _minutosDe(String hora) {
    final partes = hora.split(':');
    return int.parse(partes[0]) * 60 + int.parse(partes[1]);
  }

  static String _horaDe(int minuto) =>
      '${_dosDigitos(minuto ~/ 60)}:${_dosDigitos(minuto % 60)}';

  static String _dosDigitos(int valor) => valor.toString().padLeft(2, '0');

  static DateTime _soloFecha(DateTime fecha) =>
      DateTime(fecha.year, fecha.month, fecha.day);

  /// Dart weekday: LUNES=1 … DOMINGO=7 — coincide con DiaSemana.index + 1.
  static int _diaDe(DiaSemana dia) => dia.index + 1;
}
