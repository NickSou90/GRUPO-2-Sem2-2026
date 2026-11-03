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
    final respuesta = await _api.get('/api/consultorios');
    final contenido = respuesta['contenido'];
    if (contenido is! List) {
      throw const FormatException('Listado de consultorios inválido.');
    }
    return [
      for (final item in contenido)
        if (item is Map) Consultorio.fromJson(Map<String, Object?>.from(item)),
    ];
  }
}

ConsultorioRepository crearConsultorioRepository({
  ApiClient? api,
  SesionActual? sesion,
}) => ConsultorioRepositoryHttp(
  api ??
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
);
