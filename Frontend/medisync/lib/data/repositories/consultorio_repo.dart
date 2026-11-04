import '../../domain/models/catalogos.dart';
import '../services/api_client.dart';
import '../services/sesion_actual.dart';

abstract interface class ConsultorioRepository {
  Future<Consultorio> darAlta({
    required int numero,
    required int piso,
    String? ubicacion,
  });

  Future<List<Consultorio>> listar();
}

class ConsultorioRepositoryHttp implements ConsultorioRepository {
  const ConsultorioRepositoryHttp(this._api);

  static const _tamanoPagina = 100;

  final ApiClient _api;

  @override
  Future<Consultorio> darAlta({
    required int numero,
    required int piso,
    String? ubicacion,
  }) async {
    final respuesta = await _api.post(
      '/api/consultorios',
      cuerpo: {
        'numero': numero,
        'piso': piso,
        if (ubicacion != null && ubicacion.isNotEmpty) 'ubicacion': ubicacion,
      },
    );
    return Consultorio.fromJson(respuesta);
  }

  @override
  Future<List<Consultorio>> listar() async {
    final consultorios = <Consultorio>[];
    var pagina = 0;
    var totalElementos = 0;

    do {
      final respuesta = await _api.get(
        '/api/consultorios',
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
          'El servidor devolvió un listado de consultorios inválido.',
        );
      }

      totalElementos = total.toInt();
      for (final elemento in contenido) {
        if (elemento is! Map) {
          throw const FormatException(
            'El servidor devolvió un consultorio inválido.',
          );
        }
        consultorios.add(
          Consultorio.fromJson(Map<String, Object?>.from(elemento)),
        );
      }

      if (contenido.isEmpty && consultorios.length < totalElementos) {
        throw const FormatException(
          'El servidor no pudo completar el listado de consultorios.',
        );
      }
      pagina++;
    } while (consultorios.length < totalElementos);

    return List.unmodifiable(consultorios);
  }
}

/// La sesión del app (CU 1.1) es la fuente del token para el repositorio HTTP.
/// Sin sesión, el ApiClient informa el error sin recurrir a tokens fijos.
ConsultorioRepository crearConsultorioRepository({
  ApiClient? api,
  SesionActual? sesion,
}) => ConsultorioRepositoryHttp(
  api ??
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
);
