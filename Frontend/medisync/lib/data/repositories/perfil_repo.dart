import '../../domain/models/datos_perfil.dart';

/// RF-05 — perfil propio del usuario autenticado (cualquier rol).
abstract interface class PerfilRepo {
  /// GET /api/usuarios/perfil.
  Future<DatosPerfil> obtener();

  /// PUT /api/usuarios/{usuarioId}: [usuarioId] debe ser el de la sesión
  /// (el backend responde 403 si no). Devuelve el perfil actualizado.
  Future<DatosPerfil> editar({
    required String usuarioId,
    required String telefono,
    required String domicilio,
    Genero? genero,
    bool? notificacionesEmail,
  });
}
