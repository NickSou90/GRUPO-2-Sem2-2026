import 'package:flutter/foundation.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../../data/services/api_error.dart';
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

  static const errorCorreo = 'Ingresá un correo electrónico válido.';

  Future<void> enviar(String correo) async {
    if (enviando) return;
    final limpio = correo.trim();
    if (!_patronCorreo.hasMatch(limpio)) return _fallar(errorCorreo);
    await _ejecutar(() => repositorio.solicitarRecuperacion(correo: limpio));
  }
}

/// RF-04 paso 2 — definir la nueva contraseña con el código del enlace.
class RestablecerPasswordViewModel extends _ModeloRecuperacion {
  RestablecerPasswordViewModel({required super.repositorio, this.token});

  /// Código `?token=` del enlace. `null`/vacío → enlace inválido.
  final String? token;

  static const errorEnlace =
      'El enlace de recuperación es inválido. Solicitá uno nuevo desde '
      '«¿Olvidaste tu contraseña?».';

  bool get enlaceValido => (token ?? '').trim().isNotEmpty;

  /// Primer error de validación o `null`; replica las reglas del backend.
  static String? validar({required String nueva, required String confirmacion}) {
    if (nueva.isEmpty || confirmacion.isEmpty) {
      return 'Completá todos los campos.';
    }
    if (nueva.length < CambiarPasswordViewModel.largoMinimo) {
      return 'La nueva contraseña debe tener al menos '
          '${CambiarPasswordViewModel.largoMinimo} caracteres.';
    }
    if (nueva != confirmacion) {
      return 'La confirmación no coincide con la nueva contraseña.';
    }
    return null;
  }

  Future<void> restablecer({
    required String nueva,
    required String confirmacion,
  }) async {
    if (enviando) return;
    if (!enlaceValido) return _fallar(errorEnlace);
    final error = validar(nueva: nueva, confirmacion: confirmacion);
    if (error != null) return _fallar(error);
    await _ejecutar(
      () => repositorio.restablecerPassword(
        token: token!.trim(),
        claveNueva: nueva,
      ),
    );
  }
}
