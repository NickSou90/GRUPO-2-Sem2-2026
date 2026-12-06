import 'package:flutter/foundation.dart';

import '../../../../data/repositories/crear_reserva_repo.dart';
import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../data/repositories/reserva_repo.dart';
import '../../../../data/services/api_error.dart';
import '../../../../data/services/pedido_anticipado.dart';
import '../../../../domain/models/catalogo_reserva.dart';
import '../../../../domain/models/disponibilidad.dart';
import '../../../../domain/models/reserva.dart';
import 'textos_reserva_orden.dart';
import '../../reservar_orden/reservar_orden_view_model.dart';
import '../../../../l10n/idioma_app.dart';

/// Máquina de estados del wizard «Reservar Orden» móvil (plan móvil 2 §5,
/// unificada en M1.4 del plan Móvil 4 con la CASCADA de la web CU 2.2):
///
/// ```
/// cargar: cargarCatalogo → listarTurnosHabilitados → especialidades
/// elegir especialidad → médicos derivados (próximo disponible)
/// elegir médico → agendasDeTurnos (una lectura del lote) unidos por fecha/consultorio
/// confirmar: agendasDeTurnos(corrida de nuevo) → confirmarReserva({turnoId, fecha, hora})
/// ```
///
/// - La agenda sale del `ReservaRepo` por constructor — sin inyección el
///   fallback es la fábrica `crearReservaRepo()` (único punto de
///   composición del repo: HTTP por defecto, `MEDISYNC_DEMO=true` el
///   demo); los errores del contrato llegan ya tipados
///   (`ApiError`) con el `mensajeDeBackend` para el banner (RNF-09).
///   La ocupación de la agenda es VIVA por diseño: el mock compartido
///   recalcula `horariosDeTurno` sobre su estado actual — lo reservado (o
///   descartado por 409) deja de ofrecerse, sin adapter `DisponibilidadDemo`
///   (se retiró con la unificación §2.1; el wiring `ocupadasViva` de la
///   revisión F1 quedó absorbido por esta lectura directa).
/// - La agenda NO se memoiza: cada selección re-consulta el repo (el demo
///   es instantáneo; con HTTP la pata mala la paga la latencia, no la
///   corrienteza del mock).
/// - Éxito: arma el `DatosConfirmacionReserva` de la web (reserva del 201 +
///   nombres vía contexto del turno del catálogo de la cascada + datos del
///   paciente) — la pantalla navega con él a la confirmación; con HTTP sin
///   congelar nombres cae a «Médico `#<id>`» como doc la web (§7.2.3).
/// - El paciente llega por constructor desde el shell (RN-08, fase de
///   conexión): con sesión real es el `usuarioId` de la sesión, default
///   `pacienteDemoId` sin sesión (tests). En modo HTTP el backend IGNORA
///   `pacienteId` (el POST y la agenda resuelven al paciente autenticado
///   por token); el parámetro solo alimenta al demo/mock (el repo demo
///   resuelve la identidad del seed).
class ReservarOrdenMovilViewModel extends ChangeNotifier {
  ReservarOrdenMovilViewModel({
    ReservaRepo? repositorio,
    this.pacienteId = pacienteDemoId,
  }) : _repositorio = repositorio ?? crearReservaRepo();

  final ReservaRepo _repositorio;

  /// Paciente dueño de la reserva (RN-08): `usuarioId` de la sesión real
  /// cuando el shell lo pasa; default demo sin sesión. En HTTP el backend
  /// lo ignora (resuelve por token) — solo alimenta al mock.
  final String pacienteId;

  CatalogoReserva? _catalogo;
  List<TurnoReservable> _turnos = const [];

  bool _cargandoDisponibilidad = true;
  bool _enviando = false;
  String? _mensajeError;
  List<String> _especialidades = const [];
  String? _especialidad;
  List<MedicoAgenda> _medicos = const [];
  MedicoAgenda? _medico;
  List<DiaDisponible> _dias = const [];
  Set<DateTime> _diasCompletos = const {};
  DateTime? _diaElegido; // día marcado en el calendario (medianoche local)
  HorarioDisponible? _horario;
  bool _disposed = false;

  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  // ─── Estados (§5) ─────────────────────────────────────────────────────────

  /// true durante la carga de agenda (catálogo, médicos u horarios).
  bool get cargandoDisponibilidad => _cargandoDisponibilidad;

  /// true cuando el catálogo y la agenda están servidos.
  bool get listo => !_cargandoDisponibilidad;

  /// true mientras viaja el POST (botón deshabilitado: doble envío).
  bool get enviando => _enviando;

  /// Texto del banner de error (null: banner oculto).
  String? get mensajeError => _mensajeError;

  // ─── Datos de la selección en cascada ─────────────────────────────────────

  /// Especialidades con turnos derivadas de la cascada (NO del catálogo
  /// pelado: el orden es el de los turnos, como derivaba el mockup).
  List<String> get especialidades => _especialidades;

  String? get especialidad => _especialidad;

  /// Médicos de la especialidad, ordenados por próximo disponible.
  List<MedicoAgenda> get medicos => _medicos;

  MedicoAgenda? get medico => _medico;

  /// Fechas con horas del médico elegido (vacío: sin disponibilidad).
  List<DiaDisponible> get dias => _dias;

  /// Fechas de atención del médico con todos los horarios reservados
  /// (calendario en rojo). Excluye fechas con lugar en otro de sus turnos.
  Set<DateTime> get diasCompletos => _diasCompletos;

  /// Día marcado en el calendario (null: ninguno).
  DateTime? get diaElegido => _diaElegido;

  /// Día elegido con sus horarios; null sin elección o si el día dejó de
  /// tener lugar (p. ej. tras recargar por un 409).
  DiaDisponible? get diaSeleccionado {
    final elegido = _diaElegido;
    if (elegido == null) return null;
    for (final dia in _dias) {
      if (_mismoDia(dia.fecha, elegido)) return dia;
    }
    return null;
  }

  static bool _mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  HorarioDisponible? get horario => _horario;

  /// Selección completa: con horario elegido basta (cascada garantiza que
  /// hay especialidad y médico previos).
  bool get seleccionCompleta => _horario != null;

  /// Texto del error de envío sin selección (texto exacto del mockup;
  /// vive centralizado en `TextosReservaOrden`, alias por compat. de tests).
  static String get mensajeSinSeleccion => TextosReservaOrden.mensajeSinSeleccion;

  /// Carga inicial del CASCADA (M1.4): catálogo + turnos habilitados del
  /// repo; las especialidades visibles salen de los turnos (con los nombres
  /// del turno y, si el transporte no los trae, del catálogo).
  Future<void> cargar() async {
    _cargandoDisponibilidad = true;
    _especialidades = const [];
    _notificar();
    // Catálogo y turnos son independientes: se lanzan juntos.
    final pedidoCatalogo = pedidoAnticipado(
      () => _repositorio.cargarCatalogo(),
    );
    final pedidoTurnos = pedidoAnticipado(
      () => _repositorio.listarTurnosHabilitados(),
    );
    try {
      _catalogo = await pedidoCatalogo;
      _turnos = await pedidoTurnos;
      _especialidades = List.unmodifiable(_nombresEspecialidadDeTurnos());
    } on ApiError catch (error) {
      // Sin catálogo/turnos la cascada queda vacía: banner (el mimo del
      // error del repo ya existe en la vista) y estados en cero.
      _mensajeError = error.mensajeDeBackend;
    }
    _cargandoDisponibilidad = false;
    _notificar();
  }

  /// Nombres de especialidad CON turnos en el orden de los turnos
  /// (`cargarEspecialidades` del mockup: Set de los turnos), resolviendo
  /// el nombre por turno → catálogo (mismo caso del HTTP sin nombre).
  List<String> _nombresEspecialidadDeTurnos() {
    final nombres = <String>[];
    for (final turno in _turnos) {
      final nombre = _nombreEspecialidadDe(turno);
      if (!nombres.contains(nombre)) nombres.add(nombre);
    }
    return nombres;
  }

  String _nombreEspecialidadDe(TurnoReservable turno) =>
      turno.nombreEspecialidad ?? _nombreEspecialidadDelCatalogo(turno.especialidadId);

  String _nombreEspecialidadDelCatalogo(int especialidadId) {
    for (final especialidad in _catalogo?.especialidades ?? const []) {
      if (especialidad.id == especialidadId) return especialidad.nombre;
    }
    return textosActuales.pacEspecialidadNumero(especialidadId);
  }

  /// Especialidad del catálogo que corresponde al nombre [nombre] del menú
  /// (con su id y si requiere pase); null si no se puede resolver.
  ReferenciaEspecialidad? referenciaDe(String nombre) {
    for (final turno in _turnos) {
      if (_nombreEspecialidadDe(turno) != nombre) continue;
      for (final especialidad in _catalogo?.especialidades ?? const []) {
        if (especialidad.id == turno.especialidadId) return especialidad;
      }
    }
    return null;
  }

  /// La especialidad elegida con su flag de pase (aviso de pase del wizard).
  ReferenciaEspecialidad? get especialidadElegida {
    final nombre = _especialidad;
    return nombre == null ? null : referenciaDe(nombre);
  }

  /// Nombres del menú cuyas especialidades exigen pase previo (RN-02).
  Set<String> get especialidadesConPase => {
    for (final nombre in _especialidades)
      if (referenciaDe(nombre)?.requierePase ?? false) nombre,
  };

  TurnoReservable? _turnoDe(int turnoId) {
    for (final turno in _turnos) {
      if (turno.id == turnoId) return turno;
    }
    return null;
  }

  /// El turno habilitado correspondiente a un slot del repo (resumen /
  /// nombres del paquete de confirmación).
  String _nombreDeConsultorio(int consultorioId) {
    for (final consultorio in _catalogo?.consultorios ?? const []) {
      if (consultorio.id == consultorioId) return consultorio.nombre;
    }
    return textosActuales.pacConsultorioNumero(consultorioId);
  }

  // ─── Cascada de selección ─────────────────────────────────────────────────

  /// Paso 1 de la cascada: provee los médicos de la especialidad Y LIMPIA
  /// médico y horario elegidos (reset en cascada del mockup). La derivación
  /// de los médicos (con su próximo disponible) consulta el repo — async.
  Future<void> elegirEspecialidad(String especialidad) async {
    _especialidad = especialidad;
    _medico = null;
    _horario = null;
    _dias = const [];
    _diasCompletos = const {};
    _diaElegido = null;
    _medicos = const [];
    _mensajeError = null;
    _notificar();
    await _recalcularMedicos();
  }

  /// Paso 2: elige el médico, limpia el horario (cascada) y sirve las
  /// fechas (`cargandoDisponibilidad` gobierna la recarga igual que la
  /// fase del POST).
  Future<void> elegirMedico(MedicoAgenda medico) async {
    _medico = medico;
    _horario = null;
    _diaElegido = null;
    _mensajeError = null;
    await _recargarHorarios();
  }

  /// Paso 3a: marca un día del calendario para listar sus horarios.
  void elegirDia(DateTime fecha) {
    _diaElegido = DateTime(fecha.year, fecha.month, fecha.day);
    _mensajeError = null;
    _notificar();
  }

  /// Paso 3b: elige el horario; cualquier error previo desaparece.
  void elegirHorario(HorarioDisponible horario) {
    _horario = horario;
    _mensajeError = null;
    _notificar();
  }

  /// Deriva los médicos de la especialidad activa con su próximo disponible
  /// y el total de horarios libres (tarjetas del mockup `renderMedicos`):
  /// consulta la agenda de TODOS los turnos de la especialidad en una sola
  /// lectura (`agendasDeTurnos`), SIN memoizar (ocupación viva), y ordena
  /// «con próximo first; sin disponibilidad al final».
  Future<void> _recalcularMedicos() async {
    final especialidadElegida = _especialidad; // capturada ANTES del await
    if (especialidadElegida == null) return;
    _cargandoDisponibilidad = true;
    _notificar();
    var medicos = const <MedicoAgenda>[];
    String? mensajeError;
    try {
      final turnosPorMedico = <int, List<TurnoReservable>>{};
      final consultoriosPorMedico = <int, Set<String>>{};
      for (final turno in _turnos) {
        if (_nombreEspecialidadDe(turno) != especialidadElegida) continue;
        (turnosPorMedico[turno.medicoId] ??= []).add(turno);
        consultoriosPorMedico[turno.medicoId] ??= {};
        consultoriosPorMedico[turno.medicoId]!.add(
          turno.nombreConsultorio ?? _nombreDeConsultorio(turno.consultorioId),
        );
      }
      final agendas = turnosPorMedico.isEmpty
          ? const <int, List<DiaDisponible>>{}
          : await _repositorio.agendasDeTurnos([
              for (final turnos in turnosPorMedico.values) ...turnos,
            ]);
      final medicosCalculados = <MedicoAgenda>[];
      for (final MapEntry(key: medicoId, value: turnos)
          in turnosPorMedico.entries) {
        final agenda = _diasDeTurnos(turnos, agendas);
        final proximo = _proximoDe(agenda);
        medicosCalculados.add(
          MedicoAgenda(
            id: medicoId,
            nombre: turnos.first.nombreMedico ?? textosActuales.pacMedicoNumero(medicoId),
            urlFoto: turnos.first.urlFotoMedico,
            consultorios: (consultoriosPorMedico[medicoId] ?? const {}).toList()
              ..sort(),
            turnos: List.unmodifiable(turnos),
            proximo: proximo,
            totalHorarios: agenda.fold(
              0,
              (suma, dia) => suma + dia.total,
            ),
          ),
        );
      }
      // Orden del mockup: con próximo disponible primero (asc por fecha-hora);
      // los sin disponibilidad van al final («9999»).
      medicosCalculados.sort(_compararProximo);
      medicos = medicosCalculados;
    } on ApiError catch (error) {
      mensajeError = error.mensajeDeBackend;
    }
    // Guard de respuesta obsoleta (cascada async, misma protección del
    // `_disposed`): la especialidad pedida se capturó ANTES de los awaits —
    // si el usuario eligió otra especialidad mientras la consulta viajaba
    // (o el VM murió), esta respuesta NO escribe estado: la que sigue en
    // vuelo es la única autorizada a bajar `cargandoDisponibilidad`.
    if (_disposed) return;
    if (_especialidad != especialidadElegida) return;
    if (mensajeError != null) {
      _mensajeError = mensajeError;
      _medicos = const [];
    } else {
      _medicos = List.unmodifiable(medicos);
    }
    _cargandoDisponibilidad = false;
    _notificar();
  }

  /// Recarga las fechas del médico elegido (elección del médico e
  /// INVALIDACIÓN tras error 409: re-consulta la agenda al repo — la
  /// ocupación viva refleja el estado post-conflicto, `renderFechas`).
  Future<void> _recargarHorarios() async {
    final medico = _medico; // capturado ANTES del await
    if (medico == null) return;
    _cargandoDisponibilidad = true;
    _notificar();
    List<DiaDisponible>? dias;
    Set<DateTime>? completos;
    String? mensajeError;
    try {
      final agendas = await _repositorio.agendasDeTurnos(medico.turnos);
      dias = _diasDeTurnos(medico.turnos, agendas);
      completos = _diasCompletosDe(medico.turnos, agendas, dias);
    } on ApiError catch (error) {
      mensajeError = error.mensajeDeBackend;
    }
    // Guard de respuesta obsoleta: que el médico SIGA siendo el pedido (y el
    // VM vivo) antes de escribir estado — la respuesta de su consulta puede
    // anidar bajo una recarga posterior o tras el `dispose()` (típico en el
    // 409 de confirmación: `confirmarReserva` re-invoca `_recargarHorarios`
    // en medio de la cascada).
    if (_disposed) return;
    if (_medico != medico) return;
    if (mensajeError != null) {
      _mensajeError = mensajeError;
    } else {
      _dias = dias ?? const [];
      _diasCompletos = completos ?? const {};
    }
    _cargandoDisponibilidad = false;
    _notificar();
  }

  /// Fechas completas de las [agendas] que NO tienen lugar en ningún otro
  /// turno del médico ([dias] ya unidos).
  Set<DateTime> _diasCompletosDe(
    List<TurnoReservable> turnos,
    Map<int, List<DiaDisponible>> agendas,
    List<DiaDisponible> dias,
  ) {
    final completos = <DateTime>{};
    for (final turno in turnos) {
      for (final dia in agendas[turno.id] ?? const <DiaDisponible>[]) {
        if (!dia.completo) continue;
        final fecha = DateTime(dia.fecha.year, dia.fecha.month, dia.fecha.day);
        if (!dias.any((d) => _mismoDia(d.fecha, fecha))) completos.add(fecha);
      }
    }
    return Set.unmodifiable(completos);
  }

  /// Fechas del médico unidas de todos sus turnos — grupos por consultorio
  /// (ids asc, orden estable), horas asc dentro de cada grupo: la misma
  /// estructura del mockup `fechasMedico`, a partir de las [agendas] del
  /// lote ya leídas del repo.
  List<DiaDisponible> _diasDeTurnos(
    List<TurnoReservable> turnos,
    Map<int, List<DiaDisponible>> agendas,
  ) {
    final porFecha = <DateTime, Map<int, List<HorarioDisponible>>>{};
    final nombreConsultorio = <int, String?>{};
    for (final turno in turnos) {
      for (final dia in agendas[turno.id] ?? const <DiaDisponible>[]) {
        if (dia.completo) continue; // sin horarios que listar
        final gruposDelDia = porFecha.putIfAbsent(dia.fecha, () => {});
        for (final grupo in dia.grupos) {
          gruposDelDia
              .putIfAbsent(grupo.consultorioId, () => [])
              .addAll(grupo.horarios);
          nombreConsultorio.putIfAbsent(
            grupo.consultorioId,
            () => grupo.consultorio,
          );
        }
      }
    }
    final fechas = porFecha.keys.toList()..sort();
    final dias = <DiaDisponible>[];
    for (final fecha in fechas) {
      final gruposPorConsultorio = porFecha[fecha]!;
      final ids = gruposPorConsultorio.keys.toList()..sort();
      var total = 0;
      final grupos = <GrupoHorarios>[];
      for (final id in ids) {
        final horarios = gruposPorConsultorio[id]!
          ..sort((a, b) => a.hora.compareTo(b.hora));
        total += horarios.length;
        grupos.add(
          GrupoHorarios(
            consultorio:
                nombreConsultorio[id] ?? _nombreDeConsultorio(id),
            consultorioId: id,
            horarios: List.unmodifiable(horarios),
          ),
        );
      }
      dias.add(DiaDisponible(fecha: fecha, grupos: grupos, total: total));
    }
    return List.unmodifiable(dias);
  }

  /// Primer horario disponible de los días (min fecha-hora): el próximo
  /// disponible de la tarjeta del mockup (`proximoTurnoMedico`).
  static HorarioDisponible? _proximoDe(List<DiaDisponible> dias) {
    HorarioDisponible? proximo;
    DateTime? momento;
    for (final dia in dias) {
      for (final grupo in dia.grupos) {
        for (final horario in grupo.horarios) {
          final candidato = horario.fechaHora;
          if (momento == null || candidato.isBefore(momento)) {
            momento = candidato;
            proximo = horario;
          }
        }
      }
    }
    return proximo;
  }

  /// Orden de tarjetas de médicos del mockup: con próximo disponible
  /// primero, asc por fecha-hora; los sin disponibilidad van al final
  /// (reemplaza `compararProximo` del `DisponibilidadDemo`).
  static int _compararProximo(MedicoAgenda a, MedicoAgenda b) {
    final momentoA = a.proximo?.fechaHora;
    final momentoB = b.proximo?.fechaHora;
    if (momentoA == null && momentoB == null) return 0;
    if (momentoA == null) return 1;
    if (momentoB == null) return -1;
    return momentoA.compareTo(momentoB);
  }

  // ─── Confirmación (cascada completa D-5) ──────────────────────────────────

  /// POST real/demo con la firma unificada del contrato (D-5):
  /// `confirmarReserva({turnoId: int, fecha: 'yyyy-MM-dd' en transporte,
  /// hora: 'HH:mm:ss'})` — el `horaTransporte` del horario elegido.
  ///
  /// - Sin selección: `mensajeError` = [mensajeSinSeleccion] y NO va al repo.
  /// - Con selección y `enviando` ya en curso: NO reenvía (protección de
  ///   doble envío) y devuelve null.
  /// - `ErrorNoEncontrado`/`ErrorConflicto` del contrato: `mensajeError` =
  ///   `mensajeDeBackend` (RNF-09 — banner 409/404 INTACTO), horario limpio
  ///   y fechas re-renderizadas con la ocupación viva del repo; devuelve null.
  /// - Éxito: arma el `DatosConfirmacionReserva` (la pantalla navega con él
  ///   a la confirmación, §2.5): reserva del 201 + `hora` del horario
  ///   elegido ('HH:mm' — el 201 no viaja con hora) + nombres por contexto
  ///   del turno (con catálogo sin nombre cae a «Médico `#<id>`» / «Consultorio
  ///   N») + datos del paciente del repo.
  Future<DatosConfirmacionReserva?> confirmarReserva() async {
    if (_enviando) return null;
    if (!seleccionCompleta) {
      _mensajeError = mensajeSinSeleccion;
      _notificar();
      return null;
    }
    _enviando = true;
    _mensajeError = null;
    _notificar();
    try {
      final horarioElegido = _horario!;
      final reserva = await _repositorio.confirmarReserva(
        turnoId: horarioElegido.turnoId,
        fecha: horarioElegido.fecha,
        hora: horarioElegido.horaTransporte, // D-5: 'HH:mm:ss'
      );
      // Los datos del paciente quedan FUERA del try del POST (separación de
      // severidades): si el repo falla en este bloque accesorio, la reserva
      // YA CREADA se conserva con `datosPaciente: null` (el ticket oculta
      // la sección) — no se muestra el banner de fallo de RESERVA ni se
      // descarta el horario como en un 409 real.
      DatosPacienteReserva? datosPaciente;
      try {
        datosPaciente = await _repositorio.datosDelPaciente();
      } on ApiError catch (_) {
        datosPaciente = null;
      }
      final turno = _turnoDe(horarioElegido.turnoId);
      return DatosConfirmacionReserva(
        reserva: reserva,
        horaInicioTurno: horarioElegido.hora,
        // Nombres POR CONTEXTO del turno de la cascada (null → el ticket
        // cae a los fallbacks `#<id>`, igual que la web con HTTP).
        // Especialidad: nombre del turno o, con HTTP (el turno no lo trae),
        // el del catálogo por id — antes quedaba «Especialidad #<id>».
        nombreEspecialidad:
            turno == null ? null : _nombreEspecialidadDe(turno),
        nombreMedico: turno?.nombreMedico ??
            (reserva.medicoId == null ? null : textosActuales.pacMedicoNumero(reserva.medicoId!)),
        nombreConsultorio: turno == null
            ? null
            : (turno.nombreConsultorio ??
                _nombreDeConsultorio(turno.consultorioId)),
        datosPaciente: datosPaciente,
      );
    } on ApiError catch (error) {
      // El horario elegido pudo dejar de valer (ocupado/agotado/404): se
      // descarta y la agenda se re-renderiza, igual que `renderFechas` del
      // mockup después de un 409.
      _mensajeError = error.mensajeDeBackend;
      _horario = null;
      await _recargarHorarios();
      return null;
    } finally {
      _enviando = false;
      _notificar();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Médico derivado de la cascada del repo con su agenda agregada (foto para
/// las tarjetas del mockup `renderMedicos`). La identidad es el ID INT del
/// contrato (dominio 100 % `int`); el nombre viaja del turno demo o cae a
/// «Médico `#<id>`» con HTTP (§7.2.3 de la web).
class MedicoAgenda {
  const MedicoAgenda({
    required this.id,
    required this.nombre,
    required this.consultorios,
    required this.turnos,
    required this.proximo,
    required this.totalHorarios,
    this.urlFoto,
  });

  /// Foto de perfil del médico; `null` muestra sus iniciales.
  final String? urlFoto;

  /// Identificador del médico en el contrato (int D-5; las tarjetas usan el
  /// nombre para el texto y este id para la clave/estado).
  final int id;

  final String nombre;

  /// Consultorios de sus turnos, asc (etiqueta «Consultorios» de la tarjeta).
  final List<String> consultorios;

  /// Turnos semanales del médico que alimenta la agenda (dominio int).
  final List<TurnoReservable> turnos;

  /// Primer horario disponible en las próximas 4 semanas (null: sin
  /// disponibilidad; las tarjetas sin disponibilidad saben el texto).
  final HorarioDisponible? proximo;

  /// Suma de horarios libres de todos sus turnos (meta de la tarjeta).
  final int totalHorarios;
}
