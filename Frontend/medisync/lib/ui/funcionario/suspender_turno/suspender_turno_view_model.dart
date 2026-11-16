// View model del CU 4.2 «Suspender turno» — `ChangeNotifier` puro.
//
// La vista NO hace HTTP: delega en `TurnoRepo` y traduce los `ApiError` a
// estado de UI (banner global y
// banners internos de los diálogos), siempre con `mensajeDeBackend`
// (RNF-09, español, nunca JSON crudo).
//
// API elegida para los diálogos: los métodos de acción (`previsualizar`,
// `confirmar`, `habilitar`) NO lanzan — devuelven `ResultadoAccion` para que
// el diálogo sepa si debe cerrarse; el detalle vive en estado expuesto
// (`preview`, `errorSuspension`, `errorHabilitacion`) y el 404 además
// enciende `cierreDialogoSolicitado` (banner global + listado recargado).
//
// La búsqueda filtra EN MEMORIA por médico o especialidad (el contrato de
// `GET /api/turnos` no tiene búsqueda textual): los textos se resuelven UNA
// vez con `obtenerDatosFormularioAlta()` porque el `TurnoDTO` viaja
// desnormalizado por ID.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/turno_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/preview_suspension.dart';
import '../../../domain/models/turno.dart';

/// Tipo del banner global de la pantalla (la vista lo mapea a `TipoBanner`).
enum TipoAviso { exito, error }

/// Banner global de la pantalla: aviso de éxito o de error bajo el encabezado.
class AvisoPantalla {
  const AvisoPantalla({required this.tipo, required this.texto});

  final TipoAviso tipo;
  final String texto;
}

/// Cómo debe reaccionar el diálogo que esperaba una acción del view model.
enum ResultadoAccion {
  /// Preview disponible (el diálogo muestra «Revisar suspensión») o acción
  /// confirmada: el diálogo se cierra y `banner` ya lleva el aviso de éxito.
  exito,

  /// `ApiError` manejable sin cerrar el diálogo: el banner interno muestra
  /// `mensajeDeBackend` y los valores editados se conservan.
  error,

  /// `ErrorNoEncontrado` (404): el turno pudo dejar de existir — el diálogo
  /// se cierra, `banner` ya tiene el aviso y el listado quedó recargado.
  cerrar,
}

/// Meses en español para `formatearFechaTurno` (formateo local es-UY, sin
/// dependencias nuevas: `pubspec.yaml` no se toca).
const List<String> _mesesDelAnio = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// Formatea una fecha `yyyy-MM-dd` (LocalDate del contrato) como
/// «28 de octubre de 2026», igual que `formatearFechaTurno` del mock-up
/// (`es-UY`: día y año numéricos, mes con nombre, sin ceros a la izquierda).
String formatearFechaTurno(String fecha) {
  final partes = fecha.split('-');
  if (partes.length != 3) {
    return fecha;
  }
  final mes = int.tryParse(partes[1]);
  final dia = int.tryParse(partes[2]);
  if (mes == null || dia == null || mes < 1 || mes > 12) {
    return fecha;
  }
  return '$dia de ${_mesesDelAnio[mes - 1]} de ${partes[0]}';
}

/// Diacríticos del español (el JS del mock descompone NFD y borra los
/// combining marks; el mapa cubre el alfabeto de los datos del dominio).
const Map<String, String> _sinDiacriticos = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
  'ñ': 'n',
};

/// Réplica de `normalizarBusquedaNombre` del mock-up: `trim` + minúsculas +
/// sin diacríticos + espacios colapsados a uno.
String _normalizarBusqueda(String texto) {
  final buffer = StringBuffer();
  for (final caracter in texto.trim().toLowerCase().split('')) {
    buffer.write(_sinDiacriticos[caracter] ?? caracter);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ');
}

class SuspenderTurnoViewModel extends ChangeNotifier {
  /// Recibe el repo por constructor (HTTP en la aplicación; fake en tests).
  /// Al construir carga el listado.
  SuspenderTurnoViewModel(this._repo) {
    cargarListado();
  }

  final TurnoRepo _repo;

  // -- Estado del listado ----------------------------------------------------

  /// Carga inicial del listado (spinner de la vista en el primer build).
  bool _cargando = false;
  bool get cargando => _cargando;

  List<Turno> _turnos = const [];
  List<Turno> get turnos => _turnos;

  /// Texto del campo de búsqueda (filtra en memoria, nunca server-side).
  String _consulta = '';
  String get consulta => _consulta;

  DiaSemana? _diaFiltro;
  DiaSemana? get diaFiltro => _diaFiltro;

  EstadoTurno? _estadoFiltro;
  EstadoTurno? get estadoFiltro => _estadoFiltro;

  /// Banner global de la pantalla (éxito o error), `null` si no hay aviso.
  AvisoPantalla? _banner;
  AvisoPantalla? get banner => _banner;

  /// Turno seleccionado para abrir los diálogos.
  Turno? _seleccionado;
  Turno? get seleccionado => _seleccionado;

  /// 404 en una acción de diálogo: el diálogo abierto debe cerrarse (el
  /// listado ya quedó recargado y `banner` lleva el aviso).
  bool _cierreDialogoSolicitado = false;
  bool get cierreDialogoSolicitado => _cierreDialogoSolicitado;

  // -- Estado del diálogo de suspensión ---------------------------------------

  /// Radio activo (default `TEMPORAL`, como el `checked` del mock-up).
  TipoSuspension _tipoElegido = TipoSuspension.TEMPORAL;
  TipoSuspension get tipoElegido => _tipoElegido;

  /// Spinner del botón «Revisar suspensión».
  bool _previsualizando = false;
  bool get previsualizando => _previsualizando;

  /// Spinner del botón «Confirmar suspensión».
  bool _confirmandoSuspension = false;
  bool get confirmandoSuspension => _confirmandoSuspension;

  /// Resultado de los pasos 4–5 (fecha de entrada en vigor + reservas).
  PreviewSuspension? _preview;
  PreviewSuspension? get preview => _preview;

  /// Texto del banner de error DENTRO del diálogo de suspensión.
  String? _errorSuspension;
  String? get errorSuspension => _errorSuspension;

  // -- Estado del diálogo de habilitación -------------------------------------

  /// Spinner del botón «Confirmar» de la habilitación.
  bool _habilitandoTurno = false;
  bool get habilitandoTurno => _habilitandoTurno;

  /// Texto del banner de error DENTRO del diálogo de habilitación (409 RN-03
  /// y otros: el diálogo conserva los valores editados).
  String? _errorHabilitacion;
  String? get errorHabilitacion => _errorHabilitacion;

  // -- Catálogos resueltos UNA vez (el `TurnoDTO` viaja por IDs) ---------------

  final Map<int, String> _nombresMedicos = {};
  final Map<int, String?> _fotosMedicos = {};
  final Map<int, String> _textosEspecialidades = {};
  final Map<int, String> _textosConsultorios = {};
  bool _catalogosCargados = false;

  /// Carga todos los turnos en UN pedido (la búsqueda filtra en memoria) y,
  /// en paralelo, los catálogos (una única vez).
  Future<void> cargarListado() async {
    _cargando = true;
    notifyListeners();
    try {
      // Future.wait engancha ambos futuros ya: un error del listado no
      // queda sin manejar mientras se esperan los catálogos.
      final resultados = await Future.wait<Object?>([
        _cargarCatalogos(),
        _repo.listarTodosLosTurnos(),
      ]);
      _turnos = List.of(resultados[1]! as List<Turno>);
    } on ApiError catch (error) {
      _banner = AvisoPantalla(
        tipo: TipoAviso.error,
        texto: error.mensajeDeBackend,
      );
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<void> _cargarCatalogos() async {
    if (_catalogosCargados) {
      return;
    }
    try {
      final datos = await _repo.obtenerDatosFormularioAlta();
      for (final medico in datos.medicos) {
        _nombresMedicos[medico.id] = medico.texto;
        _fotosMedicos[medico.id] = medico.urlFoto;
      }
      for (final especialidad in datos.especialidades) {
        _textosEspecialidades[especialidad.id] = especialidad.texto;
      }
      for (final consultorio in datos.consultorios) {
        _textosConsultorios[consultorio.id] = consultorio.texto;
      }
      _catalogosCargados = true;
    } on ApiError catch (error) {
      _banner = AvisoPantalla(
        tipo: TipoAviso.error,
        texto: error.mensajeDeBackend,
      );
      notifyListeners();
    }
  }

  /// Texto del campo de búsqueda (el filtrado es en memoria, al renderizar).
  void buscar(String consulta) {
    _consulta = consulta;
    notifyListeners();
  }

  void filtrarPorDia(DiaSemana? dia) {
    _diaFiltro = dia;
    notifyListeners();
  }

  void filtrarPorEstado(EstadoTurno? estado) {
    _estadoFiltro = estado;
    notifyListeners();
  }

  /// Turnos visibles: combina búsqueda por médico/especialidad con filtros
  /// locales de día de la semana y estado.
  List<Turno> get turnosFiltrados {
    final busqueda = _normalizarBusqueda(_consulta);
    return _turnos.where((turno) {
      if (_diaFiltro != null && turno.diaSemana != _diaFiltro) {
        return false;
      }
      if (_estadoFiltro != null && turno.estado != _estadoFiltro) {
        return false;
      }
      if (busqueda.isEmpty) {
        return true;
      }
      final medico = _normalizarBusqueda(nombreMedicoDe(turno));
      final especialidad = _normalizarBusqueda(textoEspecialidadDe(turno));
      return medico.contains(busqueda) || especialidad.contains(busqueda);
    }).toList();
  }

  /// Nombre completo del médico del turno (resuelto por ID; si el catálogo
  /// aún no cargó o no lo trae, cae al ID para no ocultar la fila).
  String nombreMedicoDe(Turno turno) =>
      _nombresMedicos[turno.medicoId] ?? '${turno.medicoId}';

  /// Foto de perfil del médico del turno; `null` si no tiene o el catálogo
  /// aún no cargó (se muestran sus iniciales).
  String? urlFotoMedicoDe(Turno turno) => _fotosMedicos[turno.medicoId];

  /// Texto de la especialidad del turno ('' si el turno no la trae).
  String textoEspecialidadDe(Turno turno) {
    final especialidadId = turno.especialidadId;
    if (especialidadId == null) {
      return '';
    }
    return _textosEspecialidades[especialidadId] ?? '$especialidadId';
  }

  /// Texto del consultorio del turno (resuelto por ID).
  String textoConsultorioDe(Turno turno) =>
      _textosConsultorios[turno.consultorioId] ?? '${turno.consultorioId}';

  /// Marca el turno que abre un diálogo y resetea el estado de ambos diálogos
  /// (equivalente al `form.reset()` + `limpiarRevision()` del mock-up).
  void seleccionarTurno(Turno turno) {
    _seleccionado = turno;
    _cierreDialogoSolicitado = false;
    _tipoElegido = TipoSuspension.TEMPORAL;
    _preview = null;
    _errorSuspension = null;
    _errorHabilitacion = null;
    notifyListeners();
  }

  /// Cambia el radio del tipo de suspensión: el mock-up descarta la revisión
  /// anterior al tocar cualquier input del formulario (`limpiarRevision`).
  void elegirTipoSuspension(TipoSuspension tipo) {
    if (_tipoElegido == tipo) {
      return;
    }
    _tipoElegido = tipo;
    _preview = null;
    _errorSuspension = null;
    notifyListeners();
  }

  /// Pasos 4–5: pide el preview (el repo manda el body ESCALAR) y lo expone
  /// para la sección «Revisar suspensión» del diálogo.
  Future<ResultadoAccion> previsualizar({
    required int turnoId,
    required TipoSuspension tipo,
  }) async {
    _previsualizando = true;
    _errorSuspension = null;
    notifyListeners();
    try {
      _preview = await _repo.previsualizarSuspension(
        turnoId: turnoId,
        tipo: tipo,
      );
      return ResultadoAccion.exito;
    } on ApiError catch (error) {
      if (error is ErrorNoEncontrado) {
        return _manejarNoEncontrado(error.mensajeDeBackend);
      }
      _errorSuspension = error.mensajeDeBackend;
      return ResultadoAccion.error;
    } finally {
      _previsualizando = false;
      notifyListeners();
    }
  }

  /// Pasos 6–7: confirma con la fecha EXACTA y la huella que mostró el
  /// preview (jamás valores recalculados por el cliente) y recarga el
  /// listado con el badge actualizado. Éxito → banner con el texto del
  /// mock-up.
  Future<ResultadoAccion> confirmar({
    required int turnoId,
    required TipoSuspension tipo,
    required String fechaEntradaEnVigor,
    required String huellaReservasConfirmadas,
  }) async {
    _confirmandoSuspension = true;
    _errorSuspension = null;
    notifyListeners();
    final Turno actualizado;
    try {
      actualizado = await _repo.confirmarSuspension(
        turnoId: turnoId,
        tipo: tipo,
        fechaEnVigorConfirmada: fechaEntradaEnVigor,
        huellaReservasConfirmadas: huellaReservasConfirmadas,
      );
    } on ApiError catch (error) {
      _confirmandoSuspension = false;
      if (error is ErrorNoEncontrado) {
        return _manejarNoEncontrado(error.mensajeDeBackend);
      }
      _errorSuspension = error.mensajeDeBackend;
      notifyListeners();
      return ResultadoAccion.error;
    }
    _confirmandoSuspension = false;
    _banner = AvisoPantalla(
      tipo: TipoAviso.exito,
      texto:
          'Suspensión confirmada desde el '
          '${formatearFechaTurno(fechaEntradaEnVigor)}. '
          'Las reservas confirmadas se mantienen.',
    );
    _reemplazarTurno(actualizado);
    return ResultadoAccion.exito;
  }

  /// Habilita el turno con el día/franja editados del diálogo. Éxito → banner
  /// «Turno habilitado correctamente.» + recarga; un 409 (RN-03) y otros
  /// errores quedan en `errorHabilitacion` SIN nada más (el diálogo conserva
  /// sus valores); 404 → banner + cierre del diálogo + recarga.
  Future<ResultadoAccion> habilitar({
    required int turnoId,
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
  }) async {
    _habilitandoTurno = true;
    _errorHabilitacion = null;
    notifyListeners();
    final Turno actualizado;
    try {
      actualizado = await _repo.habilitarTurno(
        turnoId: turnoId,
        diaSemana: diaSemana,
        horaInicio: horaInicio,
        horaFin: horaFin,
      );
    } on ApiError catch (error) {
      _habilitandoTurno = false;
      if (error is ErrorNoEncontrado) {
        return _manejarNoEncontrado(error.mensajeDeBackend);
      }
      _errorHabilitacion = error.mensajeDeBackend;
      notifyListeners();
      return ResultadoAccion.error;
    }
    _habilitandoTurno = false;
    _banner = const AvisoPantalla(
      tipo: TipoAviso.exito,
      texto: 'Turno habilitado correctamente.',
    );
    _reemplazarTurno(actualizado);
    return ResultadoAccion.exito;
  }

  /// Tras suspender/habilitar solo cambia ESE turno: se reemplaza con el que
  /// devolvió el backend en lugar de recargar todos los consultorios (la
  /// recarga completa demoraba ~2 s el cierre del diálogo).
  void _reemplazarTurno(Turno actualizado) {
    _turnos = [
      for (final turno in _turnos)
        turno.id == actualizado.id ? actualizado : turno,
    ];
    notifyListeners();
  }

  /// 404 en una acción de diálogo: el turno pudo dejar de existir — banner
  /// global, pedido de cierre del diálogo y listado refrescado.
  Future<ResultadoAccion> _manejarNoEncontrado(String mensaje) async {
    _banner = AvisoPantalla(tipo: TipoAviso.error, texto: mensaje);
    _cierreDialogoSolicitado = true;
    notifyListeners();
    await cargarListado();
    return ResultadoAccion.cerrar;
  }
}
