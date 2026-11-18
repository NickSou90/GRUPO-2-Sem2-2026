/// Contrato de la gestión de credenciales (funcionalidades compartidas:
/// RF-03 Cambiar contraseña y RF-04 Recuperar contraseña) y de la activación
/// de cuentas internas (RF-27).
///
/// Separado de `SesionRepo` (CU 1.1 login/logout) para no mezclar el ciclo
/// de vida de la sesión con la gestión de la cuenta.
abstract interface class CuentaRepo {
  /// RF-03 — POST /api/auth/cambiar-password (autenticado). Responde 204 o
  /// lanza `ApiError` con el `detail` en español del backend (p. ej. «La
  /// contraseña actual es incorrecta.»).
  Future<void> cambiarPassword({
    required String claveActual,
    required String claveNueva,
  });

  /// RF-04 paso 1 — POST /api/auth/recuperar-password (público). El backend
  /// responde 204 exista o no la cuenta (RNF-09); solo falla con 400 si el
  /// correo no tiene formato válido.
  Future<void> solicitarRecuperacion({required String correo});

  /// RF-04 paso 2 — POST /api/auth/restablecer-password (público). [token]
  /// es el código del enlace recibido por correo (`?token=`).
  Future<void> restablecerPassword({
    required String token,
    required String claveNueva,
  });

  /// RF-27 (CU 3.3, cierre) — POST /api/auth/activar-cuenta (público). [token]
  /// es el código del enlace de activación que recibe el usuario interno al
  /// ser dado de alta (`?token=`); con él define su primera contraseña.
  Future<void> activarCuenta({
    required String token,
    required String claveNueva,
  });
}
