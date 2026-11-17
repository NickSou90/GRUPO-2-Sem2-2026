import 'dart:typed_data';

/// Foto de perfil propia del usuario autenticado (cualquier rol).
///
/// Ninguna operación recibe un id: el backend siempre actúa sobre el usuario
/// de la sesión. La URL que se devuelve es firmada y dura pocos minutos.
abstract interface class FotoPerfilRepo {
  /// GET /api/usuarios/perfil/foto — `null` si el usuario no tiene foto.
  Future<String?> obtenerUrl();

  /// PUT /api/usuarios/perfil/foto (multipart, parte `foto`). Carga o
  /// reemplaza la foto y devuelve la URL nueva (`null` si el backend la
  /// guardó pero no pudo firmarla en ese momento).
  Future<String?> cargar({
    required String nombreArchivo,
    required Uint8List bytes,
    required String tipoContenido,
  });

  /// DELETE /api/usuarios/perfil/foto — idempotente.
  Future<void> eliminar();
}
