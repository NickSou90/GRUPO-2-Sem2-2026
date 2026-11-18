import '../services/api_client.dart';
import 'cuenta_repo.dart';

/// Implementación real de [CuentaRepo]. RF-03 es autenticada (el
/// [ApiClient] adjunta el JWT de la sesión); las rutas de RF-04 y la
/// activación de RF-27 son PÚBLICAS (`sinToken: true`): el usuario no tiene
/// sesión cuando olvidó la clave ni antes de activar su cuenta.
class CuentaRepoHttp implements CuentaRepo {
  // ignore: prefer_initializing_formals
  CuentaRepoHttp({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// RF-03 — body con las claves EXACTAS de `CambioPasswordRequest`.
  @override
  Future<void> cambiarPassword({
    required String claveActual,
    required String claveNueva,
  }) async {
    await _api.post(
      '/api/auth/cambiar-password',
      cuerpo: {'passwordActual': claveActual, 'passwordNueva': claveNueva},
    );
  }

  /// RF-04 paso 1 — body de `RecuperarPasswordRequest`.
  @override
  Future<void> solicitarRecuperacion({required String correo}) async {
    await _api.post(
      '/api/auth/recuperar-password',
      sinToken: true,
      cuerpo: {'email': correo.trim()},
    );
  }

  /// RF-04 paso 2 — body de `ResetPasswordRequest`.
  @override
  Future<void> restablecerPassword({
    required String token,
    required String claveNueva,
  }) async {
    await _api.post(
      '/api/auth/restablecer-password',
      sinToken: true,
      cuerpo: {'tokenRecuperacion': token, 'passwordNueva': claveNueva},
    );
  }

  /// RF-27 — body de `ActivarCuentaRequest`. Pública: el usuario todavía no
  /// tiene contraseña ni sesión.
  @override
  Future<void> activarCuenta({
    required String token,
    required String claveNueva,
  }) async {
    await _api.post(
      '/api/auth/activar-cuenta',
      sinToken: true,
      cuerpo: {'tokenActivacion': token, 'passwordNueva': claveNueva},
    );
  }
}
