import '../../domain/models/sesion.dart';

/// Contrato del CU 1.1 Iniciar Sesión. La sesión se GUARDA en `SesionActual`
/// (data/services, §6.6), NO acá: el repositorio solo dialoga con la API.
abstract interface class SesionRepo {
  /// POST /api/auth/login (público). Devuelve la [Sesion] o lanza `ApiError`.
  /// La UI SOLO captura `ApiError` y [CodigoVerificacionRequerido]: todo lo
  /// demás lo normaliza la implementación (§6.3 y §6.4).
  ///
  /// Verificación en dos pasos: si la cuenta la tiene activa y no se manda
  /// [codigo], el backend envía un código por correo (202) y se lanza
  /// [CodigoVerificacionRequerido]; se repite el login con el código.
  Future<Sesion> iniciarSesion({
    required String correo,
    required String clave,
    String? codigo,
  });

  /// POST /api/auth/logout (autenticado). Revoca el token actual en el backend.
  Future<void> cerrarSesion();
}

/// La contraseña es correcta pero la cuenta tiene verificación en dos pasos:
/// se envió un código de 6 dígitos a [correo] (parcialmente oculto, p. ej.
/// `j***@gmail.com`). No es un error: la vista pasa al paso del código.
class CodigoVerificacionRequerido implements Exception {
  const CodigoVerificacionRequerido(this.correo);

  final String correo;

  @override
  String toString() => 'CodigoVerificacionRequerido($correo)';
}
