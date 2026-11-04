import '../../domain/models/sesion.dart';

/// Contrato del CU 1.1 Iniciar Sesión. La sesión se GUARDA en `SesionActual`
/// (data/services, §6.6), NO acá: el repositorio solo dialoga con la API.
abstract interface class SesionRepo {
  /// POST /api/auth/login (público). Devuelve la [Sesion] o lanza `ApiError`.
  /// La UI SOLO captura `ApiError`: todo lo demás lo normaliza la
  /// implementación (§6.3 y §6.4).
  Future<Sesion> iniciarSesion({required String correo, required String clave});

  /// POST /api/auth/logout (autenticado). Revoca el token actual en el backend.
  Future<void> cerrarSesion();
}
