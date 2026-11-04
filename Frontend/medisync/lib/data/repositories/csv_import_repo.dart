import 'dart:typed_data';

import '../../domain/models/reporte_importacion.dart';
import '../services/api_client.dart';
import '../services/sesion_actual.dart';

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

/// [sesion] es la sesión del app (CU 1.1) y alimenta el [TokenProviderSesion].
/// Sin sesión (p. ej. tests aislados) se usa una [SesionActual] vacía: el
/// [ApiClient] lanza `ErrorSesion` al primer uso, sin tokens de prueba.
CsvImportRepository crearCsvImportRepository({SesionActual? sesion}) =>
    CsvImportRepositoryHttp(
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
    );
