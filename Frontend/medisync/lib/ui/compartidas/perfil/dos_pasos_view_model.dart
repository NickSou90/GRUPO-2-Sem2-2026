import 'package:flutter/foundation.dart';

import '../../../data/repositories/dos_pasos_repo.dart';
import '../../../data/services/api_error.dart';

/// Sección «Seguridad» del perfil: estado de la verificación en dos pasos y
/// los diálogos para activarla (contraseña → código por correo) o
/// desactivarla (contraseña).
class DosPasosViewModel extends ChangeNotifier {
  DosPasosViewModel({required this.repositorio});

  final DosPasosRepo repositorio;

  static final RegExp _patronCodigo = RegExp(r'^\d{6}$');

  bool _cargando = false;
  bool? _activa;
  String? _errorCarga;

  bool _procesando = false;
  String? _error; // error del diálogo abierto, en español
  String? _correoDelCodigo; // no-null → el diálogo de activación pide el código
  String? _exito; // aviso en la sección tras activar o desactivar

  bool get cargando => _cargando;
  bool? get activa => _activa;
  String? get errorCarga => _errorCarga;
  bool get procesando => _procesando;
  String? get error => _error;
  String? get correoDelCodigo => _correoDelCodigo;
  String? get exito => _exito;

  Future<void> cargar() async {
    _cargando = true;
    _errorCarga = null;
    notifyListeners();
    try {
      _activa = await repositorio.estaActiva();
    } on ApiError catch (error) {
      _errorCarga = error.mensajeDeBackend;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  /// Al abrir un diálogo: sin errores ni código pendiente de un intento anterior.
  void prepararDialogo() {
    _error = null;
    _correoDelCodigo = null;
    _exito = null;
    notifyListeners();
  }

  /// Activación, paso 1: con la contraseña correcta el backend manda el código.
  Future<bool> solicitarActivacion(String clave) async {
    if (clave.isEmpty) return _fallar('Ingresa tu contraseña.');
    return _ejecutar(() async {
      _correoDelCodigo = await repositorio.solicitarActivacion(clave: clave);
    });
  }

  /// Activación, paso 2: con el código correcto queda activa.
  Future<bool> activar(String codigo) async {
    final limpio = codigo.trim();
    if (!_patronCodigo.hasMatch(limpio)) {
      return _fallar('Ingresa el código de 6 dígitos que te enviamos por correo.');
    }
    return _ejecutar(() async {
      await repositorio.activar(codigo: limpio);
      _activa = true;
      _correoDelCodigo = null;
      _exito = 'Verificación en dos pasos activada. '
          'La próxima vez que inicies sesión te pediremos un código.';
    });
  }

  Future<bool> desactivar(String clave) async {
    if (clave.isEmpty) return _fallar('Ingresa tu contraseña.');
    return _ejecutar(() async {
      await repositorio.desactivar(clave: clave);
      _activa = false;
      _exito = 'Verificación en dos pasos desactivada.';
    });
  }

  bool _fallar(String mensaje) {
    _error = mensaje;
    notifyListeners();
    return false;
  }

  Future<bool> _ejecutar(Future<void> Function() accion) async {
    _procesando = true;
    _error = null;
    notifyListeners();
    try {
      await accion();
      return true;
    } on ApiError catch (error) {
      _error = error.mensajeDeBackend;
      return false;
    } finally {
      _procesando = false;
      notifyListeners();
    }
  }
}
