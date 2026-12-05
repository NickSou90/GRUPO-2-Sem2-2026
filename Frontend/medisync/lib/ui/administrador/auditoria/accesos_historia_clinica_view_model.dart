import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/accesos_historia_clinica_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/acceso_historia_clinica.dart';

/// Estado del registro de accesos a historias clínicas del administrador.
/// Los filtros se aplican en el servidor; cada cambio vuelve a la primera
/// página y «Cargar más» agrega la siguiente. Una respuesta que llega
/// después de otro cambio de filtro se descarta.
class AccesosHistoriaClinicaViewModel extends ChangeNotifier {
  AccesosHistoriaClinicaViewModel({
    required AccesosHistoriaClinicaRepository repositorio,
    this.tamanoPagina = 20,
    this.demoraBusqueda = const Duration(milliseconds: 400),
  }) : _repo = repositorio;

  final AccesosHistoriaClinicaRepository _repo;
  final int tamanoPagina;

  /// Espera tras tipear la cédula antes de consultar.
  final Duration demoraBusqueda;

  FiltroAccesosHistoriaClinica _filtro = const FiltroAccesosHistoriaClinica();
  List<AccesoHistoriaClinica> _accesos = const [];
  int _total = 0;
  int _paginasCargadas = 0;
  bool _cargando = false;
  bool _cargandoMas = false;
  String? _error;
  int _consulta = 0;
  Timer? _demora;
  bool _cerrado = false;

  FiltroAccesosHistoriaClinica get filtro => _filtro;
  List<AccesoHistoriaClinica> get accesos => _accesos;
  int get total => _total;
  bool get cargando => _cargando;
  bool get cargandoMas => _cargandoMas;
  String? get error => _error;

  /// Quedan accesos en el servidor.
  bool get hayMas => _accesos.length < _total;

  /// La cédula escrita todavía no es válida (no se consulta hasta que lo sea).
  bool get cedulaIncompleta =>
      _filtro.cedula.isNotEmpty && !_cedulaValida.hasMatch(_filtro.cedula);

  static final _cedulaValida = RegExp(r'^\d{7,8}$');

  /// Primera página con el filtro actual.
  Future<void> cargar() async {
    _demora?.cancel();
    final consulta = ++_consulta;
    _cargando = true;
    _cargandoMas = false;
    _error = null;
    _notificar();
    try {
      final pagina = await _repo.listar(_filtro, tamano: tamanoPagina);
      if (consulta != _consulta) return;
      _accesos = pagina.accesos;
      _total = pagina.total;
      _paginasCargadas = 1;
    } on ApiError catch (error) {
      if (consulta != _consulta) return;
      _fallo(error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (consulta != _consulta) return;
      _fallo(error.message);
    }
    if (consulta != _consulta) return;
    _cargando = false;
    _notificar();
  }

  void _fallo(String mensaje) {
    _error = mensaje;
    _accesos = const [];
    _total = 0;
  }

  /// Página siguiente.
  Future<void> cargarMas() async {
    if (_cargando || _cargandoMas || !hayMas) return;
    final consulta = _consulta;
    _cargandoMas = true;
    _error = null;
    _notificar();
    try {
      final pagina = await _repo.listar(
        _filtro,
        pagina: _paginasCargadas,
        tamano: tamanoPagina,
      );
      if (consulta != _consulta) return;
      final vistos = {for (final acceso in _accesos) acceso.id};
      final nuevos = pagina.accesos
          .where((acceso) => !vistos.contains(acceso.id))
          .toList();
      _accesos = List.unmodifiable([..._accesos, ...nuevos]);
      _paginasCargadas++;
      // si el servidor no trae nada nuevo se da por completo (sin pedir de más)
      _total = nuevos.isEmpty ? _accesos.length : pagina.total;
    } on ApiError catch (error) {
      if (consulta != _consulta) return;
      _error = error.mensajeDeBackend;
    } on FormatException catch (error) {
      if (consulta != _consulta) return;
      _error = error.message;
    }
    if (consulta != _consulta) return;
    _cargandoMas = false;
    _notificar();
  }

  /// Cédula del paciente (se descartan puntos, guiones y espacios). Consulta
  /// tras [demoraBusqueda] sin tipear, cuando queda vacía o con 7 u 8 dígitos.
  void cambiarCedula(String texto) {
    final cedula = texto.replaceAll(RegExp(r'[.\-\s]'), '');
    if (cedula == _filtro.cedula) return;
    _filtro = _filtro.copiar(cedula: cedula);
    _demora?.cancel();
    if (!cedulaIncompleta) _demora = Timer(demoraBusqueda, cargar);
    _notificar();
  }

  /// `true` permitidos, `false` denegados, `null` todos.
  void elegirPermitido(bool? permitido) =>
      _aplicar(_filtro.copiar(permitido: () => permitido));

  /// Día inicial; si queda después de «hasta», «hasta» se descarta.
  void elegirDesde(DateTime? fecha) {
    final hasta = _filtro.hasta;
    _aplicar(
      _filtro.copiar(
        desde: () => fecha,
        hasta: () => fecha != null && hasta != null && hasta.isBefore(fecha)
            ? null
            : hasta,
      ),
    );
  }

  /// Día final; si queda antes de «desde», «desde» se descarta.
  void elegirHasta(DateTime? fecha) {
    final desde = _filtro.desde;
    _aplicar(
      _filtro.copiar(
        hasta: () => fecha,
        desde: () => fecha != null && desde != null && desde.isAfter(fecha)
            ? null
            : desde,
      ),
    );
  }

  void limpiarFiltros() => _aplicar(const FiltroAccesosHistoriaClinica());

  void _aplicar(FiltroAccesosHistoriaClinica nuevo) {
    if (nuevo == _filtro) return;
    _filtro = nuevo;
    if (cedulaIncompleta) {
      _notificar();
      return;
    }
    cargar();
  }

  void _notificar() {
    if (!_cerrado) notifyListeners();
  }

  @override
  void dispose() {
    _cerrado = true;
    _demora?.cancel();
    super.dispose();
  }
}
