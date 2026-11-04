import '../../domain/models/orden_emision.dart';
import '../services/api_client.dart';
import '../services/sesion_actual.dart';

class PaginaReservasEmision {
  const PaginaReservasEmision({
    required this.reservas,
    required this.pagina,
    required this.totalElementos,
  });

  final List<ReservaParaEmision> reservas;
  final int pagina;
  final int totalElementos;
}

abstract interface class OrdenEmisionRepository {
  Future<PaginaReservasEmision> buscarReservas({
    int? identificador,
    String? nombre,
    String? cedula,
    String? medico,
    required int pagina,
  });

  Future<OrdenEmitida> emitir(int identificadorOrden);
}

class OrdenEmisionRepositoryHttp implements OrdenEmisionRepository {
  const OrdenEmisionRepositoryHttp(this._api);

  static const _tamanoPagina = 50;

  final ApiClient _api;

  @override
  Future<PaginaReservasEmision> buscarReservas({
    int? identificador,
    String? nombre,
    String? cedula,
    String? medico,
    required int pagina,
  }) async {
    final respuesta = await _api.get(
      '/api/reservas/pendientes-emision',
      query: {
        if (identificador != null) 'identificador': '$identificador',
        if (nombre != null && nombre.trim().isNotEmpty) 'nombre': nombre.trim(),
        if (cedula != null && cedula.trim().isNotEmpty) 'cedula': cedula.trim(),
        if (medico != null && medico.trim().isNotEmpty) 'medico': medico.trim(),
        'page': '$pagina',
        'size': '$_tamanoPagina',
        'sort': 'hora,asc',
      },
    );
    final contenido = respuesta['contenido'];
    final numeroPagina = respuesta['pagina'];
    final totalElementos = respuesta['totalElementos'];
    if (contenido is! List ||
        numeroPagina is! num ||
        totalElementos is! num ||
        numeroPagina.toInt() != pagina ||
        totalElementos < 0) {
      throw const FormatException(
        'El servidor devolvió una búsqueda de reservas inválida.',
      );
    }

    return PaginaReservasEmision(
      reservas: [
        for (final item in contenido)
          if (item is Map)
            ReservaParaEmision.fromJson(Map<String, Object?>.from(item))
          else
            throw const FormatException(
              'El servidor devolvió una reserva con formato inválido.',
            ),
      ],
      pagina: pagina,
      totalElementos: totalElementos.toInt(),
    );
  }

  @override
  Future<OrdenEmitida> emitir(int identificadorOrden) async {
    final respuesta = await _api.post(
      '/api/reservas/$identificadorOrden/emitir',
    );
    final orden = OrdenEmitida.fromJson(respuesta);
    if (orden.reservaId != identificadorOrden) {
      throw const FormatException(
        'El servidor emitió una orden distinta a la seleccionada.',
      );
    }
    return orden;
  }
}

/// [sesion] es la sesión del app (CU 1.1) y alimenta el [TokenProviderSesion].
/// Sin sesión (p. ej. tests aislados) se usa una [SesionActual] vacía: el
/// [ApiClient] lanza `ErrorSesion` al primer uso, sin tokens de prueba.
OrdenEmisionRepository crearOrdenEmisionRepository({SesionActual? sesion}) =>
    OrdenEmisionRepositoryHttp(
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
    );
