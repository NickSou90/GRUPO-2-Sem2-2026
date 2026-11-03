import '../../domain/models/catalogos.dart';
import '../services/api_client.dart';
import '../services/sesion_actual.dart';

abstract interface class UsuarioRepository {
  Future<List<Usuario>> listar();

  Future<void> darDeBaja(int usuarioId);
}

class UsuarioRepositoryHttp implements UsuarioRepository {
  const UsuarioRepositoryHttp(this._api);

  static const _tamanoPagina = 100;

  final ApiClient _api;

  @override
  Future<List<Usuario>> listar() async {
    final usuarios = <Usuario>[];
    var pagina = 0;
    var totalElementos = 0;

    do {
      final respuesta = await _api.get(
        '/api/usuarios',
        query: {'page': '$pagina', 'size': '$_tamanoPagina'},
      );
      final contenido = respuesta['contenido'];
      final total = respuesta['totalElementos'];
      final numeroPagina = respuesta['pagina'];

      if (contenido is! List ||
          total is! num ||
          total < 0 ||
          numeroPagina is! num ||
          numeroPagina.toInt() != pagina) {
        throw const FormatException(
          'El servidor devolvió un listado de usuarios inválido.',
        );
      }

      totalElementos = total.toInt();
      for (final elemento in contenido) {
        if (elemento is! Map) {
          throw const FormatException(
            'El servidor devolvió un usuario inválido.',
          );
        }
        usuarios.add(Usuario.fromJson(Map<String, Object?>.from(elemento)));
      }

      if (contenido.isEmpty && usuarios.length < totalElementos) {
        throw const FormatException(
          'El servidor no pudo completar el listado de usuarios.',
        );
      }
      pagina++;
    } while (usuarios.length < totalElementos);

    return List.unmodifiable(usuarios);
  }

  @override
  Future<void> darDeBaja(int usuarioId) =>
      _api.delete('/api/usuarios/$usuarioId');
}

/// Obtiene el JWT desde la sesión actual, sin mantener tokens fijos.
UsuarioRepository crearUsuarioRepository({SesionActual? sesion}) =>
    UsuarioRepositoryHttp(
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
    );
