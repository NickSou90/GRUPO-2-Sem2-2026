import 'package:flutter/foundation.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../l10n/idioma_app.dart';
import '../perfil/cambiar_password_view_model.dart';

enum EstadoRecuperacion { inactivo, enviando, error, exito }

/// Base común de los dos pasos de RF-04: estado, banner de error y la
/// ejecución protegida de la llamada al repositorio.
abstract class _ModeloRecuperacion extends ChangeNotifier {
  _ModeloRecuperacion({required this.repositorio});

  final CuentaRepo repositorio;

  EstadoRecuperacion _estado = EstadoRecuperacion.inactivo;
  String? _banner;

  EstadoRecuperacion get estado => _estado;
  bool get enviando => _estado == EstadoRecuperacion.enviando;
  bool get exito => _estado == EstadoRecuperacion.exito;
  String? get banner => _banner;

  void descartarBanner() {
    if (_banner == null) return;
    _banner = null;
    if (_estado == EstadoRecuperacion.error) {
      _estado = EstadoRecuperacion.inactivo;
    }
    notifyListeners();
  }

  void _fallar(String mensaje) {
    _banner = mensaje;
    _estado = EstadoRecuperacion.error;
    notifyListeners();
  }

  Future<void> _ejecutar(Future<void> Function() llamada) async {
    _estado = EstadoRecuperacion.enviando;
    _banner = null;
    notifyListeners();
    try {
      await llamada();
      _estado = EstadoRecuperacion.exito;
    } on ApiError catch (e) {
      _banner = e.mensajeDeBackend;
      _estado = EstadoRecuperacion.error;
    } finally {
      notifyListeners();
    }
  }
}

/// RF-04 paso 1 — pedir el enlace de recuperación por correo.
class SolicitarRecuperacionViewModel extends _ModeloRecuperacion {
  SolicitarRecuperacionViewModel({required super.repositorio});

  static final RegExp _patronCorreo = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String get errorCorreo => textosActuales.recuperarErrorCorreo;

  Future<void> enviar(String correo) async {
    if (enviando) return;
    final limpio = correo.trim();
    if (!_patronCorreo.hasMatch(limpio)) return _fallar(errorCorreo);
    await _ejecutar(() => repositorio.solicitarRecuperacion(correo: limpio));
  }
}

/// Base de las pantallas que abren un enlace del correo con `?token=` y
/// definen una contraseña con él: restablecer (RF-04 paso 2) y activar la
/// cuenta interna (RF-27). Comparten validación, estado y manejo de errores;
/// cada una solo cambia el mensaje de enlace inválido y la llamada al backend.
abstract class DefinirPasswordViewModel extends _ModeloRecuperacion {
  DefinirPasswordViewModel({required super.repositorio, this.token});

  /// Código `?token=` del enlace. `null`/vacío → enlace inválido.
  final String? token;

  /// Mensaje que se muestra cuando el enlace no trae token.
  String get mensajeEnlaceInvalido;

  /// Cómo se nombra la contraseña en los mensajes de validación: «nueva
  /// contraseña» al restablecer (`true`); «contraseña» al activar (`false`),
  /// porque el usuario todavía no tiene ninguna.
  bool get esClaveNueva => true;

  bool get enlaceValido => (token ?? '').trim().isNotEmpty;

  /// Primer error de validación o `null`; replica las reglas del backend.
  /// [claveNueva] elige el nombre de la contraseña en los mensajes
  /// ([esClaveNueva]).
  static String? validar({
    required String nueva,
    required String confirmacion,
    bool claveNueva = true,
  }) {
    final textos = textosActuales;
    const largo = CambiarPasswordViewModel.largoMinimo;
    if (nueva.isEmpty || confirmacion.isEmpty) {
      return textos.comunCompletaTodosLosCampos;
    }
    if (nueva.length < largo) {
      return claveNueva
          ? textos.claveNuevaMuyCorta(largo)
          : textos.claveMuyCorta(largo);
    }
    if (nueva != confirmacion) {
      return claveNueva
          ? textos.claveNuevaNoCoincide
          : textos.claveNoCoincide;
    }
    return null;
  }

  /// Llamada al backend propia de cada pantalla.
  Future<void> _enviarAlBackend(String token, String nueva);

  Future<void> definir({
    required String nueva,
    required String confirmacion,
  }) async {
    if (enviando) return;
    if (!enlaceValido) return _fallar(mensajeEnlaceInvalido);
    final error = validar(
      nueva: nueva,
      confirmacion: confirmacion,
      claveNueva: esClaveNueva,
    );
    if (error != null) return _fallar(error);
    await _ejecutar(() => _enviarAlBackend(token!.trim(), nueva));
  }
}

/// RF-04 paso 2 — definir la nueva contraseña con el código del enlace.
class RestablecerPasswordViewModel extends DefinirPasswordViewModel {
  RestablecerPasswordViewModel({required super.repositorio, super.token});

  static String get errorEnlace => textosActuales.restablecerEnlaceInvalido;

  /// Se mantiene por compatibilidad con los usos existentes.
  static String? validar({
    required String nueva,
    required String confirmacion,
  }) => DefinirPasswordViewModel.validar(
    nueva: nueva,
    confirmacion: confirmacion,
  );

  @override
  String get mensajeEnlaceInvalido => errorEnlace;

  @override
  Future<void> _enviarAlBackend(String token, String nueva) =>
      repositorio.restablecerPassword(token: token, claveNueva: nueva);

  Future<void> restablecer({
    required String nueva,
    required String confirmacion,
  }) => definir(nueva: nueva, confirmacion: confirmacion);
}

/// RF-27 (CU 3.3, cierre) — el usuario interno define su primera contraseña
/// con el código del enlace de activación que recibió al ser dado de alta.
class ActivarCuentaViewModel extends DefinirPasswordViewModel {
  ActivarCuentaViewModel({required super.repositorio, super.token});

  static String get errorEnlace => textosActuales.activarEnlaceInvalido;

  @override
  String get mensajeEnlaceInvalido => errorEnlace;

  @override
  bool get esClaveNueva => false;

  @override
  Future<void> _enviarAlBackend(String token, String nueva) =>
      repositorio.activarCuenta(token: token, claveNueva: nueva);
}
