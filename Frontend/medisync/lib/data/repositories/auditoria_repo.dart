import '../../domain/models/registro_auditoria.dart';
import '../services/api_client.dart';
import '../services/sesion_actual.dart';

/// Registro de auditoría del administrador (`GET /api/auditoria`).
abstract interface class AuditoriaRepository {
  /// Una página del registro que cumple [filtro], lo más reciente primero.
  /// Los `ApiError` propagan tal cual (la vista muestra `mensajeDeBackend`).
  Future<PaginaAuditoria> listar(
    FiltroAuditoria filtro, {
    int pagina = 0,
    int tamano = 20,
  });
}

class AuditoriaRepositoryHttp implements AuditoriaRepository {
  const AuditoriaRepositoryHttp(this._api);

  final ApiClient _api;

  @override
  Future<PaginaAuditoria> listar(
    FiltroAuditoria filtro, {
    int pagina = 0,
    int tamano = 20,
  }) async {
    final respuesta = await _api.get(
      '/api/auditoria',
      query: {...queryDe(filtro), 'pagina': '$pagina', 'tamano': '$tamano'},
    );
    final contenido = respuesta['contenido'];
    final total = respuesta['totalElementos'];
    if (contenido is! List || total is! num) {
      throw const FormatException(
        'El servidor devolvió un registro de auditoría inválido.',
      );
    }
    return PaginaAuditoria(
      registros: List.unmodifiable([
        for (final elemento in contenido)
          if (elemento is Map)
            RegistroAuditoria.fromJson(Map<String, Object?>.from(elemento))
          else
            throw const FormatException(
              'El servidor devolvió un registro de auditoría inválido.',
            ),
      ]),
      total: total.toInt(),
    );
  }

  /// Query de los filtros: `usuario` (texto), `perfil` o `tipoActor=SISTEMA`
  /// y `desde`/`hasta` como `yyyy-MM-dd` (días inclusivos).
  static Map<String, String> queryDe(FiltroAuditoria filtro) {
    final usuario = filtro.usuario.trim();
    final tipo = filtro.tipo;
    return {
      if (usuario.isNotEmpty) 'usuario': usuario,
      if (tipo != null && tipo.perfil != null)
        'perfil': tipo.perfil!.name.toUpperCase(),
      if (tipo == TipoUsuarioAuditoria.sistema) 'tipoActor': 'SISTEMA',
      if (filtro.desde != null) 'desde': _fecha(filtro.desde!),
      if (filtro.hasta != null) 'hasta': _fecha(filtro.hasta!),
    };
  }

  static String _fecha(DateTime fecha) =>
      '${fecha.year.toString().padLeft(4, '0')}-'
      '${fecha.month.toString().padLeft(2, '0')}-'
      '${fecha.day.toString().padLeft(2, '0')}';
}

/// La sesión del app es la fuente del token (mismo patrón que los demás
/// repositorios del administrador).
AuditoriaRepository crearAuditoriaRepository({
  ApiClient? api,
  SesionActual? sesion,
}) => AuditoriaRepositoryHttp(
  api ??
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
);
