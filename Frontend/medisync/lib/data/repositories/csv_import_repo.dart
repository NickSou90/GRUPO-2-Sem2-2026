import 'dart:typed_data';

import '../../domain/models/reporte_importacion.dart';
import '../services/api_client.dart';
import '../services/token_provider.dart';

enum TipoImportacionCsv {
  especialidad('/api/altaMasiva/especialidad'),
  paciente('/api/altaMasiva/paciente'),
  consultorio('/api/altaMasiva/consultorios'),
  usuario('/api/altaMasiva/usuario');

  const TipoImportacionCsv(this.ruta);

  final String ruta;
}

abstract interface class CsvImportRepository {
  Future<ReporteImportacion> importar({
    required TipoImportacionCsv tipo,
    required String nombreArchivo,
    required Uint8List bytes,
  });
}

class CsvImportRepositoryHttp implements CsvImportRepository {
  const CsvImportRepositoryHttp(this._api);

  final ApiClient _api;

  @override
  Future<ReporteImportacion> importar({
    required TipoImportacionCsv tipo,
    required String nombreArchivo,
    required Uint8List bytes,
  }) async {
    final respuesta = await _api.postMultipart(
      tipo.ruta,
      nombreArchivo: nombreArchivo,
      bytes: bytes,
    );
    return ReporteImportacion.fromJson(respuesta);
  }
}

CsvImportRepository crearCsvImportRepository() => CsvImportRepositoryHttp(
  ApiClient(
    tokenProvider: const TokenProviderFijo(
      String.fromEnvironment('API_AUTH_TOKEN'),
    ),
  ),
);
