import 'dart:typed_data';

import '../services/api_client.dart';
import 'foto_perfil_repo.dart';

/// Implementación real de [FotoPerfilRepo] (rutas autenticadas: el
/// [ApiClient] adjunta el JWT de la sesión).
class FotoPerfilRepoHttp implements FotoPerfilRepo {
  // ignore: prefer_initializing_formals
  FotoPerfilRepoHttp({required ApiClient api}) : _api = api;

  static const _ruta = '/api/usuarios/perfil/foto';

  final ApiClient _api;

  @override
  Future<String?> obtenerUrl() async => _url(await _api.get(_ruta));

  @override
  Future<String?> cargar({
    required String nombreArchivo,
    required Uint8List bytes,
    required String tipoContenido,
  }) async => _url(
    await _api.putMultipartForm(
      _ruta,
      campos: const {},
      archivos: [
        MultipartFormFile(
          nombreCampo: 'foto',
          nombreArchivo: nombreArchivo,
          bytes: bytes,
          tipoContenido: tipoContenido,
        ),
      ],
    ),
  );

  @override
  Future<void> eliminar() => _api.delete(_ruta);

  /// `FotoPerfilDTO` es `{ url }`; una URL vacía se trata como «sin foto».
  static String? _url(Map<String, Object?> json) {
    final url = json['url'];
    return url is String && url.trim().isNotEmpty ? url : null;
  }
}
