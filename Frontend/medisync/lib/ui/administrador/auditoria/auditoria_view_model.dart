import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/auditoria_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/registro_auditoria.dart';

/// Estado del registro de auditoría del administrador. Los filtros se
/// aplican en el servidor; cada cambio vuelve a la primera página y
/// «Cargar más» agrega la siguiente. Una respuesta que llega después de
/// otro cambio de filtro se descarta.
///
/// Los días nunca se cortan: el listado llega del más reciente al más
/// antiguo, así que mientras queden páginas el último día traído puede
/// estar incompleto y queda en espera (no se muestra). Si una página no
/// completa ningún día nuevo, se pide la siguiente sola: cada carga agrega
/// al menos un día entero.
class AuditoriaViewModel extends ChangeNotifier {
  AuditoriaViewModel({
    required AuditoriaRepository repositorio,
    this.tamanoPagina = 20,
    this.demoraBusqueda = const Duration(milliseconds: 400),
  }) : _repo = repositorio;

  final AuditoriaRepository _repo;
  final int tamanoPagina;

  /// Espera tras tipear en el buscador antes de consultar.
  final Duration demoraBusqueda;

  FiltroAuditoria _filtro = const FiltroAuditoria();
  List<RegistroAuditoria> _registros = const [];
  int _total = 0;
  int _paginasCargadas = 0;
  bool _cargando = false;
  bool _cargandoMas = false;
  String? _error;
  int _consulta = 0;
  Timer? _demora;
  bool _cerrado = false;

  FiltroAuditoria get filtro => _filtro;

  /// Registros a mostrar: solo días completos.
  List<RegistroAuditoria> get registros {
    if (!hayMas || _registros.isEmpty) return _registros;
    final ultimoDia = _dia(_registros.last.fecha);
    return List.unmodifiable(
      _registros.where((registro) => _dia(registro.fecha) != ultimoDia),
    );
  }

  int get total => _total;
  bool get cargando => _cargando;
  bool get cargandoMas => _cargandoMas;
  String? get error => _error;

  /// Quedan registros en el servidor.
  bool get hayMas => _registros.length < _total;

  /// Primera página con el filtro actual (y las que hagan falta para
  /// completar el primer día).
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
      _registros = pagina.registros;
      _total = pagina.total;
      _paginasCargadas = 1;
      await _completarDia(consulta, visiblesAntes: 0);
    } on ApiError catch (error) {
      if (consulta != _consulta) return;
      _error = error.mensajeDeBackend;
      _registros = const [];
      _total = 0;
    } on FormatException catch (error) {
      if (consulta != _consulta) return;
      _error = error.message;
      _registros = const [];
      _total = 0;
    }
    if (consulta != _consulta) return;
    _cargando = false;
    _notificar();
  }

  /// Siguientes páginas, hasta sumar al menos un día completo.
  Future<void> cargarMas() async {
    if (_cargando || _cargandoMas || !hayMas) return;
    final consulta = _consulta;
    final visiblesAntes = registros.length;
    _cargandoMas = true;
    _error = null;
    _notificar();
    try {
      if (await _siguientePagina(consulta)) {
        await _completarDia(consulta, visiblesAntes: visiblesAntes);
      }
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

  /// Pide páginas mientras queden y no se haya completado ningún día nuevo
  /// respecto de los [visiblesAntes] registros que ya se mostraban.
  Future<void> _completarDia(int consulta, {required int visiblesAntes}) async {
    while (hayMas && registros.length <= visiblesAntes) {
      if (!await _siguientePagina(consulta)) return;
    }
  }

  /// Agrega la página siguiente. false si la respuesta quedó vieja o vino
  /// vacía (para no pedir páginas sin fin).
  Future<bool> _siguientePagina(int consulta) async {
    final pagina = await _repo.listar(
      _filtro,
      pagina: _paginasCargadas,
      tamano: tamanoPagina,
    );
    if (consulta != _consulta) return false;
    final vistos = {for (final registro in _registros) registro.id};
    final nuevos = pagina.registros
        .where((registro) => !vistos.contains(registro.id))
        .toList();
    _registros = List.unmodifiable([..._registros, ...nuevos]);
    _total = pagina.total;
    _paginasCargadas++;
    if (nuevos.isEmpty) {
      // el servidor no trae más aunque el total diga otra cosa: se da por completo
      _total = _registros.length;
      return false;
    }
    return true;
  }

  static DateTime _dia(DateTime fecha) =>
      DateTime(fecha.year, fecha.month, fecha.day);

  /// Texto del buscador (nombre, apellido o cédula): consulta tras
  /// [demoraBusqueda] sin tipear.
  void cambiarUsuario(String texto) {
    if (texto == _filtro.usuario) return;
    _filtro = _filtro.copiar(usuario: texto);
    _demora?.cancel();
    _demora = Timer(demoraBusqueda, cargar);
    _notificar();
  }

  void elegirTipo(TipoUsuarioAuditoria? tipo) =>
      _aplicar(_filtro.copiar(tipo: () => tipo));

  /// Día inicial; si queda después de «hasta», «hasta» se descarta.
  void elegirDesde(DateTime? fecha) {
    final hasta = _filtro.hasta;
    _aplicar(
      _filtro.copiar(
        desde: () => fecha,
        hasta: () =>
            fecha != null && hasta != null && hasta.isBefore(fecha) ? null : hasta,
      ),
    );
  }

  /// Día final; si queda antes de «desde», «desde» se descarta.
  void elegirHasta(DateTime? fecha) {
    final desde = _filtro.desde;
    _aplicar(
      _filtro.copiar(
        hasta: () => fecha,
        desde: () =>
            fecha != null && desde != null && desde.isAfter(fecha) ? null : desde,
      ),
    );
  }

  void limpiarFiltros() => _aplicar(const FiltroAuditoria());

  void _aplicar(FiltroAuditoria nuevo) {
    if (nuevo == _filtro) return;
    _filtro = nuevo;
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
