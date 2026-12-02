// Vista-modelo de «Reservar Orden V2» (CU 2.2, fase visual). Sostiene la
// cascada del mock-up: especialidad → médicos (ordenados por próximo
// disponible) → horarios (fechas agrupadas por consultorio con desplegable
// integrado) → confirmación. Toda la lógica vive ACA — la vista solo dibuja
// y traduce interacción a llamadas tipadas del modelo.
//
// Manejo de errores: `on ApiError catch` con el banner `mensajeDeBackend`
// tal como sale del repo (RNF-09). Sin `ApiClient`/`TokenProvider`: el
// `ReservaRepoMock` entra por inyección con default en la vista (plan §4.3).
//
// El paquete `DatosConfirmacionReserva` se compone con nombres resueltos +
// `horaInicioTurno` del horario elegido + datos del paciente: viaja como
// `extra` de navegación hacia la ruta de confirmación (`RutaApp.
// pacienteReservaConfirmada`), que es lo que la FASE VISUAL sostiene.
import 'package:flutter/material.dart';

import '../../../data/repositories/reserva_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/catalogo_reserva.dart';
import '../../../domain/models/disponibilidad.dart';
import '../../../domain/models/reserva.dart';
import '../../../domain/models/turno.dart';
import '../../componentes/banner_mensaje.dart';

/// Textos que la lógica produce (transcripciones del mock-up/plan §8).
abstract final class TextosReservarOrden {
  /// Banner al confirmar sin horario elegido (display del mock).
  static const String bannerSinSeleccion =
      'Selecciona especialidad, médico y horario para confirmar la reserva.';

  /// Texto del slot «Próximo disponible» sin agenda.
  static const String textoSinDisponibilidad =
      'Sin disponibilidad en las próximas cuatro semanas';

  /// Mensaje cuando la agenda del médico quedó vacía (cupo/suspensión).
  static const String textoSinHorarios =
      'No hay horarios disponibles para este médico en las próximas cuatro semanas.';
}

/// Estados de carga de la pantalla: `cargando` (catálogo en vuelo), `listo`
/// (cascada operable), `vacio` (sin especialidades con turnos) y `enviando`
/// (confirmación en curso).
enum EstadoReservar { cargando, listo, vacio, enviando }

/// Médico derivado de la especialidad seleccionada: agrupa sus turnos y
/// calcula su próximo horario libre («Próximo disponible: …») y el total de
/// franjas. Sin disponibilidad → `proximo == null` (queda al final del filtro).
class MedicoDisponibilidad {
  const MedicoDisponibilidad({
    required this.medicoId,
    required this.nombre,
    required this.consultorios,
    required this.turnos,
    required this.totalHorarios,
    this.proximo,
    this.urlFoto,
  });

  final int medicoId;

  /// Foto de perfil del médico; `null` muestra sus iniciales.
  final String? urlFoto;

  /// «Médico `#<id>`» cuando el transporte no trae nombre (fase lógica).
  final String nombre;

  /// Nombres de presentación de los consultorios donde atiende este turno.
  final List<String> consultorios;
  final List<TurnoReservable> turnos;
  final int totalHorarios;
  final HorarioDisponible? proximo;
}

/// Paquete de confirmación que la vista manda como `extra` de navegación
/// (plan §7 M4): reserva del 201 + nombres resueltos del contexto de la
/// cascada + la hora del horario elegido + datos del paciente.
class DatosConfirmacionReserva {
  const DatosConfirmacionReserva({
    required this.reserva,
    required this.horaInicioTurno,
    this.nombreEspecialidad,
    this.nombreMedico,
    this.nombreConsultorio,
    this.datosPaciente,
  });

  final Reserva reserva;
  /// «HH:mm» del horario elegido (el 201 sin hora impone `horario.hora`).
  final String horaInicioTurno;
  final String? nombreEspecialidad;
  final String? nombreMedico;
  final String? nombreConsultorio;
  final DatosPacienteReserva? datosPaciente;
}

class ReservarOrdenViewModel extends ChangeNotifier {
  ReservarOrdenViewModel(this._repo);

  final ReservaRepo _repo;

  bool _descartada = false; // guard: nada notifica tras `dispose()`
  EstadoReservar _estado = EstadoReservar.cargando;
  (TipoBanner, String)? _banner;
  CatalogoReserva? _catalogo;
  List<TurnoReservable> _turnos = const [];
  int? _especialidadId;
  List<MedicoDisponibilidad> _medicos = const [];
  int? _medicoId;
  List<DiaDisponible> _diasDelMedico = const [];
  Set<DateTime> _diasCompletosDelMedico = const {};
  bool _calculandoAgenda = false; // agenda (médicos/horarios) en cálculo
  HorarioDisponible? _horarioElegido;
  DateTime? _diaElegido; // día marcado en el calendario (medianoche local)
  DatosConfirmacionReserva? _confirmacion;

  /// Horarios por `turnoId` calculados al elegir la especialidad (el mock los
  /// memoiza igual); tras un 409 se invalida y refresca para el médico activo.
  final Map<int, List<DiaDisponible>> _cacheHorarios = {};

  // -- Lectura para la vista y los widget tests -----------------------------
  EstadoReservar get estado => _estado;
  (TipoBanner, String)? get banner => _banner;
  CatalogoReserva? get catalogo => _catalogo;
  int? get especialidadId => _especialidadId;
  List<MedicoDisponibilidad> get medicos => _medicos;
  int? get medicoId => _medicoId;
  List<DiaDisponible> get diasDelMedico => _diasDelMedico;

  /// Fechas de atención del médico con todos los horarios reservados
  /// (medianoche local). Excluye fechas con lugar en otro de sus turnos.
  Set<DateTime> get diasCompletosDelMedico => _diasCompletosDelMedico;
  bool get calculandoAgenda => _calculandoAgenda;
  HorarioDisponible? get horarioElegido => _horarioElegido;
  DateTime? get diaElegido => _diaElegido;
  DatosConfirmacionReserva? get confirmacion => _confirmacion;

  /// Día del calendario elegido con sus horarios; `null` sin elección o si
  /// el día dejó de tener disponibilidad (p. ej. tras refrescar por un 409).
  DiaDisponible? get diaSeleccionado {
    final elegido = _diaElegido;
    if (elegido == null) return null;
    for (final dia in _diasDelMedico) {
      if (mismoDia(dia.fecha, elegido)) return dia;
    }
    return null;
  }

  /// Igualdad de calendario (año, mes y día), sin importar la hora.
  static bool mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Especialidades del catálogo que tienen al menos un turno habilitado
  /// (misma regla del mock `cargarOpcionesEspecialidad()`).
  List<ReferenciaEspecialidad> get especialidadesConTurnos {
    final idsConTurnos = {for (final turno in _turnos) turno.especialidadId};
    return (_catalogo?.especialidades ?? const [])
        .where((especialidad) => idsConTurnos.contains(especialidad.id))
        .toList();
  }

  /// Texto del bloque de resumen: «Fecha y horario elegidos».
  String? get textoResumen =>
      _horarioElegido == null ? null : textoDelHorario(_horarioElegido!);

  // -- Formateo es-UY (el proyecto NO depende de `intl`) -------------------
  static String nombreDia(DateTime fecha) =>
      DiaSemana.values[fecha.weekday - 1].etiqueta;

  /// Encabezado del calendario: «Noviembre 2026».
  static String tituloMes(DateTime mes) {
    final nombre = _nombreMes(mes.month);
    return '${nombre[0].toUpperCase()}${nombre.substring(1)} ${mes.year}';
  }

  static String _nombreMes(int mes) => switch (mes) {
        1 => 'enero',
        2 => 'febrero',
        3 => 'marzo',
        4 => 'abril',
        5 => 'mayo',
        6 => 'junio',
        7 => 'julio',
        8 => 'agosto',
        9 => 'septiembre',
        10 => 'octubre',
        11 => 'noviembre',
        _ => 'diciembre',
      };

  /// «28 de octubre de 2026» (resumen, badge y tarjeta de fecha).
  static String fechaLarga(DateTime fecha) =>
      '${fecha.day} de ${_nombreMes(fecha.month)} de ${fecha.year}';

  /// «28 de October» (línea «Próximo disponible» del mock, sin año).
  static String fechaCorta(DateTime fecha) =>
      '${fecha.day} de ${_nombreMes(fecha.month)}';

  /// Titular de la tarjeta de fecha: «Miércoles 28 de octubre de 2026 · 11 ho
  /// rarios» con el plural correcto.
  static String textoFechaTarjeta(DiaDisponible dia) =>
      '${nombreDia(dia.fecha)} ${fechaLarga(dia.fecha)} · '
      '${dia.total} ${dia.total == 1 ? 'horario' : 'horarios'}';

  /// Cuerpo de la línea del mock sin el prefijo: «Miércoles 28 de octubre · 09:00 h» (la vista antepone «Próximo disponible:»).
  static String textoProximo(HorarioDisponible horario) =>
      '${nombreDia(horario.fecha)} ${fechaCorta(horario.fecha)} · '
      '${horario.hora} h';

  /// Resumen elegido: «Miércoles 28 de octubre de 2026, 09:00».
  static String textoDelHorario(HorarioDisponible horario) =>
      '${nombreDia(horario.fecha)} ${fechaLarga(horario.fecha)}, '
      '${horario.hora}';

  /// Badge de la sección horarios con la selección actual (mock):
  /// «28 de octubre de 2026, 09:00» — misma trama sin el nombre del día.
  static String textoBadgeSeleccion(HorarioDisponible horario) =>
      '${fechaLarga(horario.fecha)}, ${horario.hora}';

  /// Ordena por fecha+hora del mock (los hijos van sin distinción extra).
  static DateTime _momentoDe(HorarioDisponible horario) {
    final partes = horario.hora.split(':');
    final hora = int.parse(partes[0]);
    final minutos = partes.length > 1 ? int.parse(partes[1]) : 0;
    return DateTime(horario.fecha.year, horario.fecha.month, horario.fecha.day,
        hora, minutos);
  }

  // -- Acciones de la cascada ---------------------------------------------

  /// Carga catálogo + turnos habilitados y prepara el estado inicial. Con
  /// ApiError muestra el banner y deja la pantalla en «Reintentar».
  Future<void> cargar() async {
    _estado = EstadoReservar.cargando;
    _banner = null;
    _aviso();
    try {
      final catalogo = await _repo.cargarCatalogo();
      final turnos = await _repo.listarTurnosHabilitados();
      _catalogo = catalogo;
      _turnos = turnos;
      _estado = especialidadesConTurnos.isEmpty
          ? EstadoReservar.vacio
          : EstadoReservar.listo;
    } on ApiError catch (error) {
      _banner = (TipoBanner.error, error.mensajeDeBackend);
      _estado = EstadoReservar.listo;
    }
    _aviso();
  }

  /// Paso 1 de la cascada: fija la especialidad, limpia las selecciones
  /// posteriores y deriva los médicos ordenados por próximo disponible
  /// («9999» de `script.js`: los sin agenda van al final). Precalcula los
  /// horarios de todos sus turnos para el desplegable de la sección horarios.
  Future<void> seleccionarEspecialidad(int? id) async {
    if (id == _especialidadId) return;
    _especialidadId = id;
    _medicos = const [];
    _medicoId = null;
    _diasDelMedico = const [];
    _diasCompletosDelMedico = const {};
    _horarioElegido = null;
    _diaElegido = null;
    _banner = null;
    _confirmacion = null;
    if (id == null) {
      _aviso();
      return;
    }
    _calculandoAgenda = true;
    _aviso();
    try {
      final turnosPorMedico = <int, List<TurnoReservable>>{};
      for (final turno in _turnos) {
        if (turno.especialidadId == id) {
          turnosPorMedico.putIfAbsent(turno.medicoId, () => []).add(turno);
        }
      }
      // La agenda de TODOS los turnos de la especialidad en una sola
      // lectura (antes: un pedido por turno y por fecha, en serie).
      await _cargarAgendas([
        for (final turnos in turnosPorMedico.values) ...turnos,
      ]);
      final medicos = <MedicoDisponibilidad>[];
      final momentos = <int, DateTime?>{};
      for (final entrada in turnosPorMedico.entries) {
        HorarioDisponible? proximo;
        DateTime? momento;
        var total = 0;
        for (final turno in entrada.value) {
          final dias = _cacheHorarios[turno.id] ?? const <DiaDisponible>[];
          for (final dia in dias) {
            for (final grupo in dia.grupos) {
              for (final horario in grupo.horarios) {
                total += 1;
                final candidato = _momentoDe(horario);
                if (momento == null || candidato.isBefore(momento)) {
                  momento = candidato;
                  proximo = horario;
                }
              }
            }
          }
        }
        momentos[entrada.key] = momento;
        medicos.add(
          MedicoDisponibilidad(
            medicoId: entrada.key,
            nombre: entrada.value.first.nombreMedico ?? 'Médico #${entrada.key}',
            urlFoto: entrada.value.first.urlFotoMedico,
            consultorios: [
              for (final turno in entrada.value)
                turno.nombreConsultorio ?? _nombreDeConsultorio(turno.consultorioId),
            ],
            turnos: List.unmodifiable(entrada.value),
            totalHorarios: total,
            proximo: proximo,
          ),
        );
      }
      medicos.sort((a, b) {
        final momentoA = momentos[a.medicoId];
        final momentoB = momentos[b.medicoId];
        if (momentoA == null && momentoB == null) return 0;
        if (momentoA == null) return 1; // sin agenda al final («9999» del mock)
        if (momentoB == null) return -1;
        return momentoA.compareTo(momentoB);
      });
      _medicos = List.unmodifiable(medicos);
    } on ApiError catch (error) {
      _banner = (TipoBanner.error, error.mensajeDeBackend);
    }
    _calculandoAgenda = false;
    _aviso();
  }

  /// Paso 2: elige el médico y une sus horarios por fecha (grupos por
  /// consultorio, ordenados por hora) desde el caché de la especialidad.
  Future<void> seleccionarMedico(int? id) async {
    if (id == _medicoId) return;
    _medicoId = id;
    _horarioElegido = null;
    _diaElegido = null;
    _banner = null;
    _confirmacion = null;
    if (id == null) {
      _diasDelMedico = const [];
      _diasCompletosDelMedico = const {};
      _aviso();
      return;
    }
    final medico = _medicoPorId(id);
    if (medico == null) return;
    _calculandoAgenda = true;
    _aviso();
    try {
      _diasDelMedico = _diasUnidosDe(medico.turnos);
      _diasCompletosDelMedico = _diasCompletosDe(medico.turnos);
    } on ApiError catch (error) {
      _banner = (TipoBanner.error, error.mensajeDeBackend);
    }
    _calculandoAgenda = false;
    _aviso();
  }

  /// Paso 3a: marca un día del calendario para listar sus horarios.
  void seleccionarDia(DateTime fecha) {
    _diaElegido = DateTime(fecha.year, fecha.month, fecha.day);
    _banner = null;
    _aviso();
  }

  /// Paso 3b: selección única del chip de hora.
  void seleccionarHorario(HorarioDisponible horario) {
    _horarioElegido = horario;
    _banner = null;
    _aviso();
  }

  /// Confirma con el horario elegido. Sin selección NO llama al repo y solo
  /// deja el banner del mock. Con selección: POST demo → éxito arma el
  /// paquete `confirmacion` (la vista navega); con ApiError muestra el
  /// banner EXACTO y refresca los horarios del médico sin perder la
  /// selección (plan §11).
  Future<void> confirmar() async {
    final horario = _horarioElegido;
    if (horario == null) {
      _banner = (TipoBanner.error, TextosReservarOrden.bannerSinSeleccion);
      _aviso();
      return;
    }
    _estado = EstadoReservar.enviando;
    _banner = null;
    _aviso();
    try {
      final reserva = await _repo.confirmarReserva(
        turnoId: horario.turnoId,
        fecha: horario.fecha,
        hora: horario.horaTransporte, // D-5: 'HH:mm:ss' del horario elegido
      );
      // Los datos del paciente son accesorios: si fallan, la reserva YA
      // CREADA se muestra igual (sin el bloque), nunca como error de reserva.
      DatosPacienteReserva? datosPaciente;
      try {
        datosPaciente = await _repo.datosDelPaciente();
      } on ApiError catch (_) {
        datosPaciente = null;
      }
      final turno = _turnoPorId(horario.turnoId);
      _confirmacion = DatosConfirmacionReserva(
        reserva: reserva,
        horaInicioTurno: horario.hora,
        nombreEspecialidad: _nombreEspecialidadDel(turno, reserva),
        nombreMedico: turno?.nombreMedico ??
            (reserva.medicoId == null ? null : 'Médico #${reserva.medicoId}'),
        nombreConsultorio:
            turno == null ? null : turno.nombreConsultorio ?? _nombreDeConsultorio(turno.consultorioId),
        datosPaciente: datosPaciente,
      );
    } on ApiError catch (error) {
      _banner = (TipoBanner.error, error.mensajeDeBackend);
      await _refrescarHorarios();
    }
    _estado = EstadoReservar.listo;
    _aviso();
  }

  /// Descarta el paquete ya consumido por la vista (tras navegar).
  void limpiarConfirmacion() {
    _confirmacion = null;
  }

  // -- Internos -------------------------------------------------------------

  MedicoDisponibilidad? _medicoPorId(int id) {
    for (final medico in _medicos) {
      if (medico.medicoId == id) return medico;
    }
    return null;
  }

  TurnoReservable? _turnoPorId(int id) {
    for (final turno in _turnos) {
      if (turno.id == id) return turno;
    }
    return null;
  }

  String _nombreEspecialidadDel(TurnoReservable? turno, Reserva reserva) {
    final delTurno = turno?.nombreEspecialidad;
    if (delTurno != null) return delTurno;
    final id = reserva.especialidadId ?? turno?.especialidadId;
    if (id == null) return 'Especialidad #?'; // no debería ocurrir en cascada
    for (final especialidad in _catalogo?.especialidades ?? const []) {
      if (especialidad.id == id) return especialidad.nombre;
    }
    return 'Especialidad #$id';
  }

  String _nombreDeConsultorio(int consultorioId) {
    for (final consultorio in _catalogo?.consultorios ?? const []) {
      if (consultorio.id == consultorioId) return consultorio.nombre;
    }
    return 'Consultorio $consultorioId';
  }

  /// Llena el caché con la agenda de los [turnos] que todavía no la tienen,
  /// en UNA lectura del lote. Los `ApiError` propagan (RNF-09).
  Future<void> _cargarAgendas(List<TurnoReservable> turnos) async {
    final faltantes = [
      for (final turno in turnos)
        if (!_cacheHorarios.containsKey(turno.id)) turno,
    ];
    if (faltantes.isEmpty) return;
    final agendas = await _repo.agendasDeTurnos(faltantes);
    for (final turno in faltantes) {
      _cacheHorarios[turno.id] = agendas[turno.id] ?? const [];
    }
  }

  /// Fechas completas de los turnos del médico que NO tienen lugar en
  /// ningún otro de sus turnos (requiere `_diasDelMedico` ya calculado).
  Set<DateTime> _diasCompletosDe(List<TurnoReservable> turnos) {
    final completos = <DateTime>{};
    for (final turno in turnos) {
      for (final dia in _cacheHorarios[turno.id] ?? const <DiaDisponible>[]) {
        if (!dia.completo) continue;
        final fecha = DateTime(dia.fecha.year, dia.fecha.month, dia.fecha.day);
        final conLugar = _diasDelMedico.any((d) => mismoDia(d.fecha, fecha));
        if (!conLugar) completos.add(fecha);
      }
    }
    return Set.unmodifiable(completos);
  }

  /// Une los días de varios turnos del médico: por fecha, con los horarios
  /// agrupados por consultorio (mismo orden estructura del mock
  /// `fechasMedico`).
  List<DiaDisponible> _diasUnidosDe(List<TurnoReservable> turnos) {
    final porFecha = <DateTime, Map<int, List<HorarioDisponible>>>{};
    final nombreConsultorio = <int, String?>{};
    for (final turno in turnos) {
      for (final dia in _cacheHorarios[turno.id] ?? const <DiaDisponible>[]) {
        if (dia.completo) continue; // va al conjunto de días completos
        final grupos = porFecha.putIfAbsent(dia.fecha, () => {});
        for (final grupo in dia.grupos) {
          final horarios = grupos.putIfAbsent(grupo.consultorioId, () => []);
          horarios.addAll(grupo.horarios);
          nombreConsultorio.putIfAbsent(
              grupo.consultorioId, () => grupo.consultorio);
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
        final horarios = gruposPorConsultorio[id]!..sort((a, b) => a.hora.compareTo(b.hora));
        total += horarios.length;
        grupos.add(GrupoHorarios(
          consultorio: nombreConsultorio[id] ?? _nombreDeConsultorio(id),
          consultorioId: id,
          horarios: List.unmodifiable(horarios),
        ));
      }
      dias.add(DiaDisponible(fecha: fecha, grupos: grupos, total: total));
    }
    return dias;
  }

  /// Tras un 409: invalida el caché del médico activo y vuelve a pedir los
  /// horarios (plan M3). No pierde la selección (plan §11).
  Future<void> _refrescarHorarios() async {
    if (_medicoId == null) return;
    final medico = _medicoPorId(_medicoId!);
    if (medico == null) return;
    try {
      // Una sola lectura del lote del médico (antes: en serie por turno).
      for (final turno in medico.turnos) {
        _cacheHorarios.remove(turno.id);
      }
      await _cargarAgendas(medico.turnos);
      _diasDelMedico = _diasUnidosDe(medico.turnos);
      _diasCompletosDelMedico = _diasCompletosDe(medico.turnos);
    } on ApiError catch (error) {
      _banner = (TipoBanner.error, error.mensajeDeBackend);
    }
  }

  void _aviso() {
    if (_descartada) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _descartada = true; // las futures en vuelo ya no notifican
    super.dispose();
  }
}
