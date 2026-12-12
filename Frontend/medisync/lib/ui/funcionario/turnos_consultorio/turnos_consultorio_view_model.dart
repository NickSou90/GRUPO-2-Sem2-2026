import 'package:flutter/foundation.dart';

import '../../../data/repositories/turno_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/busqueda_texto.dart';
import '../../../domain/models/turno.dart';
import '../../../l10n/idioma_app.dart';

/// Criterios para ordenar los turnos de un consultorio.
enum OrdenTurnosConsultorio { dia, medico, especialidad }

class TurnosConsultorioViewModel extends ChangeNotifier {
  TurnosConsultorioViewModel(this._repo);

  final TurnoRepo _repo;
  bool _descartado = false;
  bool _cargandoConsultorios = false;
  bool _consultoriosCargados = false;
  bool _buscando = false;
  List<Referencia> _consultorios = const [];
  List<Referencia> _especialidades = const [];
  List<Referencia> _medicos = const [];
  String _nombreConsultorio = '';
  int? _pisoConsultorio;
  List<Turno> _todosTurnos = const [];
  List<Turno> _turnos = const [];
  int? _consultorioId;
  DiaSemana? _diaSemana;
  OrdenTurnosConsultorio _orden = OrdenTurnosConsultorio.dia;
  bool _ascendente = true;
  String? _error;
  bool _busquedaRealizada = false;

  bool get cargandoConsultorios => _cargandoConsultorios;
  bool get consultoriosCargados => _consultoriosCargados;
  bool get buscando => _buscando;
  List<Referencia> get consultorios => _consultorios;
  List<Referencia> get consultoriosFiltrados {
    final nombre = _nombreConsultorio;
    return _consultorios
        .where((consultorio) {
          final nombreGenerado = consultorio.numero == null
              ? ''
              : textosActuales.funConsultorioMinuscula(consultorio.numero!);
          final coincideNombre =
              nombre.trim().isEmpty ||
              contieneBusqueda(consultorio.texto, nombre) ||
              contieneBusqueda(nombreGenerado, nombre) ||
              contieneBusqueda(consultorio.ubicacion ?? '', nombre);
          return coincideNombre &&
              (_pisoConsultorio == null ||
                  consultorio.piso == _pisoConsultorio);
        })
        .toList(growable: false);
  }

  List<int> get pisosConsultorios =>
      _consultorios
          .map((consultorio) => consultorio.piso)
          .whereType<int>()
          .toSet()
          .toList()
        ..sort();
  String get nombreConsultorio => _nombreConsultorio;
  int? get pisoConsultorio => _pisoConsultorio;
  List<Turno> get turnos => _turnos;
  int? get consultorioId => _consultorioId;
  DiaSemana? get diaSemana => _diaSemana;
  OrdenTurnosConsultorio get orden => _orden;
  bool get ascendente => _ascendente;
  String? get error => _error;
  bool get busquedaRealizada => _busquedaRealizada;

  String etiquetaConsultorio(int id) {
    for (final consultorio in _consultorios) {
      if (consultorio.id == id) {
        final numero = consultorio.numero;
        if (numero == null) return consultorio.texto;
        final ubicacion = consultorio.ubicacion == null
            ? ''
            : ' · ${consultorio.ubicacion}';
        return textosActuales.funConsultorioConUbicacion(numero, ubicacion);
      }
    }
    return textosActuales.funConsultorioNumeral(id);
  }

  String nombreMedico(int id) {
    for (final medico in _medicos) {
      if (medico.id == id) return medico.texto;
    }
    return textosActuales.pacMedicoNumero(id);
  }

  /// Foto de perfil del médico; `null` sin foto (se muestran sus iniciales).
  String? urlFotoMedico(int id) {
    for (final medico in _medicos) {
      if (medico.id == id) return medico.urlFoto;
    }
    return null;
  }

  String nombreEspecialidad(int? id) {
    if (id == null) return textosActuales.funSinEspecialidad;
    for (final especialidad in _especialidades) {
      if (especialidad.id == id) return especialidad.texto;
    }
    return textosActuales.pacEspecialidadNumero(id);
  }

  void _aviso() {
    if (!_descartado) notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }

  Future<void> cargarConsultorios() async {
    if (_cargandoConsultorios) return;
    _cargandoConsultorios = true;
    _error = null;
    _aviso();
    try {
      final datos = await _repo.obtenerDatosFormularioAlta();
      _consultorios = datos.consultorios;
      _especialidades = datos.especialidades;
      _medicos = datos.medicos;
      _consultoriosCargados = true;
    } on ApiError catch (error) {
      _error = error.mensajeDeBackend;
      _consultorios = const [];
      _consultoriosCargados = false;
    } on FormatException {
      _error = textosActuales.funErrorListadoConsultorios;
      _consultorios = const [];
      _consultoriosCargados = false;
    } on ArgumentError {
      _error = textosActuales.funErrorDatosConsultorios;
      _consultorios = const [];
      _consultoriosCargados = false;
    } finally {
      _cargandoConsultorios = false;
      _aviso();
    }
  }

  void seleccionarConsultorio(int? consultorioId) {
    _consultorioId = consultorioId;
    _todosTurnos = const [];
    _turnos = const [];
    _busquedaRealizada = false;
    _error = null;
    _aviso();
  }

  void filtrarNombreConsultorio(String nombre) {
    _nombreConsultorio = nombre;
    _actualizarConsultorioFiltrado();
    _aviso();
  }

  void filtrarPisoConsultorio(int? piso) {
    _pisoConsultorio = piso;
    _actualizarConsultorioFiltrado();
    _aviso();
  }

  void _actualizarConsultorioFiltrado() {
    if (_consultorioId != null &&
        !consultoriosFiltrados.any(
          (consultorio) => consultorio.id == _consultorioId,
        )) {
      _consultorioId = null;
      _todosTurnos = const [];
      _turnos = const [];
      _busquedaRealizada = false;
    }
  }

  void seleccionarDia(DiaSemana? diaSemana) {
    _diaSemana = diaSemana;
    if (_busquedaRealizada) {
      _aplicarFiltroDia();
    }
    _aviso();
  }

  Future<void> buscar() async {
    final consultorioId = _consultorioId;
    if (_buscando || consultorioId == null) return;

    _buscando = true;
    _busquedaRealizada = false;
    _error = null;
    _turnos = const [];
    _aviso();
    try {
      final turnos = await _repo.listarTurnosDeConsultorio(consultorioId);
      _todosTurnos = turnos;
      _aplicarFiltroDia();
      _busquedaRealizada = true;
    } on ApiError catch (error) {
      _error = error.mensajeDeBackend;
    } on FormatException {
      _error = textosActuales.funErrorListadoTurnos;
    } on ArgumentError {
      _error = textosActuales.funErrorDatosTurnos;
    } finally {
      _buscando = false;
      _aviso();
    }
  }

  void ordenar(OrdenTurnosConsultorio orden, bool ascendente) {
    _orden = orden;
    _ascendente = ascendente;
    if (_busquedaRealizada) {
      _aplicarFiltroDia();
    }
    _aviso();
  }

  void _aplicarFiltroDia() {
    final dia = _diaSemana;
    _turnos =
        (dia == null
              ? [..._todosTurnos]
              : _todosTurnos.where((turno) => turno.diaSemana == dia).toList())
          ..sort(_comparar);
  }

  int _comparar(Turno a, Turno b) {
    final porCampo = switch (_orden) {
      OrdenTurnosConsultorio.dia => 0,
      OrdenTurnosConsultorio.medico => compararSinTildes(
        nombreMedico(a.medicoId),
        nombreMedico(b.medicoId),
      ),
      OrdenTurnosConsultorio.especialidad => compararSinTildes(
        nombreEspecialidad(a.especialidadId),
        nombreEspecialidad(b.especialidadId),
      ),
    };
    if (porCampo != 0) return _ascendente ? porCampo : -porCampo;
    // Por día y hora (también como desempate de los otros criterios).
    final porDia = a.diaSemana.index.compareTo(b.diaSemana.index);
    final porHora = porDia != 0 ? porDia : a.horaInicio.compareTo(b.horaInicio);
    final porDiaYHora = porHora != 0 ? porHora : a.id.compareTo(b.id);
    return _orden == OrdenTurnosConsultorio.dia && !_ascendente
        ? -porDiaYHora
        : porDiaYHora;
  }
}
