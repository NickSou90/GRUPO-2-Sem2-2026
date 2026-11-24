import '../../domain/models/datos_perfil.dart';
import '../services/api_client.dart';
import '../services/api_error.dart';
import 'perfil_repo.dart';

/// Implementación real de [PerfilRepo] (rutas autenticadas: el [ApiClient]
/// adjunta el JWT de la sesión).
class PerfilRepoHttp implements PerfilRepo {
  // ignore: prefer_initializing_formals
  PerfilRepoHttp({required ApiClient api}) : _api = api;

  final ApiClient _api;

  @override
  Future<DatosPerfil> obtener() async =>
      _decodificar(await _api.get('/api/usuarios/perfil'));

  /// Body con las claves EXACTAS de `EditarPerfilRequest`. `genero` nulo no
  /// modifica el valor guardado (así lo trata el backend).
  @override
  Future<DatosPerfil> editar({
    required String usuarioId,
    required String telefono,
    required String domicilio,
    Genero? genero,
  }) async {
    final respuesta = await _api.put(
      '/api/usuarios/${Uri.encodeComponent(usuarioId)}',
      cuerpo: {
        'telefono': telefono.trim(),
        'domicilio': domicilio.trim(),
        'genero': genero?.name,
      },
    );
    return _decodificar(respuesta);
  }

  @override
  Future<DatosPerfil> editarNotificacionesEmail({
    required String usuarioId,
    required bool habilitadas,
  }) async {
    final respuesta = await _api.put(
      '/api/usuarios/${Uri.encodeComponent(usuarioId)}',
      cuerpo: {'notificacionesEmail': habilitadas},
    );
    return _decodificar(respuesta);
  }

  DatosPerfil _decodificar(Map<String, Object?> json) {
    try {
      return DatosPerfil.desdeJson(json);
    } on ArgumentError {
      throw const ErrorServidor(
        'La respuesta del servidor no es un perfil válido.',
      );
    }
  }
}
