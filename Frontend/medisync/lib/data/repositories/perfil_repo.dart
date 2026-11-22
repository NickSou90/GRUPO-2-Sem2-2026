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
  });

  /// PUT /api/usuarios/{usuarioId} solo con `notificacionesEmail`: guarda la
  /// preferencia de avisos por correo del paciente sin tocar el resto del
  /// perfil (el backend conserva los campos ausentes). Devuelve el perfil
  /// actualizado.
  Future<DatosPerfil> editarNotificacionesEmail({
    required String usuarioId,
    required bool habilitadas,
  });
}
