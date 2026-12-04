import '../../domain/models/notificacion.dart';
import '../services/api_client.dart';

/// Notificaciones de la interfaz del usuario autenticado (campana de la
/// barra), para cualquier perfil.
abstract interface class NotificacionesRepo {
  /// `GET /api/notificaciones`: las más recientes primero.
  Future<List<Notificacion>> listar();

  /// `GET /api/notificaciones/no-leidas`: cuántas faltan ver.
  Future<int> contarNoLeidas();

  /// `POST /api/notificaciones/leidas`: marca todas como leídas.
  Future<void> marcarLeidas();

  /// `DELETE /api/notificaciones/{id}`: la borra de la bandeja (el correo y
  /// el push ya enviados no cambian).
  Future<void> eliminar(int id);

  /// `DELETE /api/notificaciones`: borra todas de la bandeja.
  Future<void> eliminarTodas();
}

class NotificacionesRepoHttp implements NotificacionesRepo {
  const NotificacionesRepoHttp(this._api);

  /// Cantidad que muestra la campana (las más recientes).
  static const tamanoListado = 20;

  final ApiClient _api;

  @override
  Future<List<Notificacion>> listar() async {
    final respuesta = await _api.get(
      '/api/notificaciones',
      query: {'pagina': '0', 'tamano': '$tamanoListado'},
    );
    final contenido = respuesta['contenido'];
    if (contenido is! List) {
      throw const FormatException(
        'El servidor devolvió un listado de notificaciones inválido.',
      );
    }
    return [
      for (final item in contenido)
        if (item is Map)
          Notificacion.fromJson(Map<String, Object?>.from(item))
        else
          throw const FormatException(
            'El servidor devolvió una notificación inválida.',
          ),
    ];
  }

  @override
  Future<int> contarNoLeidas() async {
    final respuesta = await _api.get(
      '/api/notificaciones/no-leidas',
      segundoPlano: true,
    );
    final cantidad = respuesta['cantidad'];
    if (cantidad is! num) {
      throw const FormatException(
        'El servidor devolvió una cantidad de notificaciones inválida.',
      );
    }
    return cantidad.toInt();
  }

  @override
  Future<void> marcarLeidas() async {
    await _api.post('/api/notificaciones/leidas');
  }

  @override
  Future<void> eliminar(int id) => _api.delete('/api/notificaciones/$id');

  @override
  Future<void> eliminarTodas() => _api.delete('/api/notificaciones');
}
