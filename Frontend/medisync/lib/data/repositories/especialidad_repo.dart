import '../../domain/models/catalogos.dart';
import '../services/api_client.dart';
import '../services/sesion_actual.dart';

abstract interface class EspecialidadRepository {
  Future<List<Especialidad>> listar();

  Future<Especialidad> configurarPasePrevio({
    required int especialidadId,
    required bool requierePase,
  });

  Future<Especialidad> darAlta({
    required String nombre,
    required String descripcion,
    required bool requierePase,
  });
}

class EspecialidadRepositoryHttp implements EspecialidadRepository {
  const EspecialidadRepositoryHttp(this._api);

  static const _tamanoPagina = 100;

  final ApiClient _api;

  @override
  Future<List<Especialidad>> listar() async {
    final especialidades = <Especialidad>[];
    var pagina = 0;
    var totalElementos = 0;

    do {
      final respuesta = await _api.get(
        '/api/especialidades',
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
          'El servidor devolvió un listado de especialidades inválido.',
        );
      }

      totalElementos = total.toInt();
      for (final elemento in contenido) {
        if (elemento is! Map) {
          throw const FormatException(
            'El servidor devolvió una especialidad inválida.',
          );
        }
        especialidades.add(
          Especialidad.fromJson(Map<String, Object?>.from(elemento)),
        );
      }

      if (contenido.isEmpty && especialidades.length < totalElementos) {
        throw const FormatException(
          'El servidor no pudo completar el listado de especialidades.',
        );
      }
      pagina++;
    } while (especialidades.length < totalElementos);

    return List.unmodifiable(especialidades);
  }

  @override
  Future<Especialidad> configurarPasePrevio({
    required int especialidadId,
    required bool requierePase,
  }) async {
    final respuesta = await _api.patch(
      '/api/especialidades/$especialidadId/pase-previo',
      cuerpo: {'requierePase': requierePase},
    );
    final especialidad = Especialidad.fromJson(respuesta);
    if (especialidad.id != especialidadId) {
      throw const FormatException(
        'El servidor devolvió una especialidad distinta a la actualizada.',
      );
    }
    return especialidad;
  }

  @override
  Future<Especialidad> darAlta({
    required String nombre,
    required String descripcion,
    required bool requierePase,
  }) async {
    final respuesta = await _api.post(
      '/api/especialidades',
      cuerpo: {
        'nombre': nombre,
        'descripcion': descripcion,
        'requierePase': requierePase,
      },
    );
    return Especialidad.fromJson(respuesta);
  }
}

/// [sesion] es la sesión del app (CU 1.1) y alimenta el [TokenProviderSesion].
/// Sin sesión (p. ej. tests aislados) se usa una [SesionActual] vacía: el
/// [ApiClient] lanza `ErrorSesion` al primer uso, sin tokens de prueba.
EspecialidadRepository crearEspecialidadRepository({SesionActual? sesion}) =>
    EspecialidadRepositoryHttp(
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
    );
