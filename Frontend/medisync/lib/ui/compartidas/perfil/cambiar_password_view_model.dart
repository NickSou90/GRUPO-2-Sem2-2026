import 'package:flutter/foundation.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../l10n/idioma_app.dart';

enum EstadoCambioPassword { inactivo, enviando, error, exito }

/// RF-03 — Cambiar contraseña (cualquier perfil autenticado).
///
/// Mismo patrón que el login: validación preventiva → estado `enviando` →
/// delegar en el repo → banner con el `detail` en español del backend.
/// Las reglas preventivas reflejan las de `AuthService.cambiarPassword`
/// (obligatorias, mínimo [largoMinimo], distinta de la actual); el backend
/// sigue siendo la fuente de verdad.
class CambiarPasswordViewModel extends ChangeNotifier {
  CambiarPasswordViewModel({required this.repositorio});

  /// Igual a `AuthService.LARGO_MINIMO_PASSWORD` del backend.
  static const largoMinimo = 6;

  final CuentaRepo repositorio;

  EstadoCambioPassword _estado = EstadoCambioPassword.inactivo;
  String? _banner;

  EstadoCambioPassword get estado => _estado;
  bool get enviando => _estado == EstadoCambioPassword.enviando;
  bool get exito => _estado == EstadoCambioPassword.exito;
  String? get banner => _banner;

  /// Vuelve al estado inicial tras un cambio exitoso, para poder cambiarla
  /// otra vez desde el mismo formulario.
  void reiniciar() {
    _estado = EstadoCambioPassword.inactivo;
    _banner = null;
    notifyListeners();
  }

  void descartarBanner() {
    if (_banner == null) return;
    _banner = null;
    if (_estado == EstadoCambioPassword.error) {
      _estado = EstadoCambioPassword.inactivo;
    }
    notifyListeners();
  }

  /// Devuelve el primer error de validación, o `null` si los datos son
  /// válidos. No toca la red.
  static String? validar({
    required String actual,
    required String nueva,
    required String confirmacion,
  }) {
    final textos = textosActuales;
    if (actual.isEmpty || nueva.isEmpty || confirmacion.isEmpty) {
      return textos.comunCompletaTodosLosCampos;
    }
    if (nueva.length < largoMinimo) {
      return textos.claveNuevaMuyCorta(largoMinimo);
    }
    if (nueva == actual) {
      return textos.claveNuevaIgualActual;
    }
    if (nueva != confirmacion) {
      return textos.claveNuevaNoCoincide;
    }
    return null;
  }

  Future<void> cambiar({
    required String actual,
    required String nueva,
    required String confirmacion,
  }) async {
    final error = validar(
      actual: actual,
      nueva: nueva,
      confirmacion: confirmacion,
    );
    if (error != null) {
      _banner = error;
      _estado = EstadoCambioPassword.error;
      notifyListeners();
      return;
    }

    _estado = EstadoCambioPassword.enviando;
    _banner = null;
    notifyListeners();

    try {
      await repositorio.cambiarPassword(claveActual: actual, claveNueva: nueva);
      _estado = EstadoCambioPassword.exito;
    } on ApiError catch (e) {
      _banner = e.mensajeDeBackend;
      _estado = EstadoCambioPassword.error;
    } finally {
      notifyListeners();
    }
  }
}
