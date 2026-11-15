import 'dart:typed_data';

import 'package:medisync/data/repositories/foto_perfil_repo.dart';
import 'package:medisync/data/services/api_error.dart';

/// Bytes mínimos con firma PNG (alcanzan para la validación del cliente).
final pngDePrueba = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0, //
]);

/// [FotoPerfilRepo] en memoria para tests de ViewModel y de vistas.
class FotoPerfilRepoFake implements FotoPerfilRepo {
  FotoPerfilRepoFake({
    this.url,
    this.errorAlObtener,
    this.errorAlCargar,
    this.errorAlEliminar,
  });

  String? url;
  ApiError? errorAlObtener;
  ApiError? errorAlCargar;
  ApiError? errorAlEliminar;

  final cargas = <({String nombreArchivo, int bytes, String tipo})>[];
  int eliminaciones = 0;

  @override
  Future<String?> obtenerUrl() async {
    if (errorAlObtener != null) throw errorAlObtener!;
    return url;
  }

  @override
  Future<String?> cargar({
    required String nombreArchivo,
    required Uint8List bytes,
    required String tipoContenido,
  }) async {
    cargas.add((
      nombreArchivo: nombreArchivo,
      bytes: bytes.length,
      tipo: tipoContenido,
    ));
    if (errorAlCargar != null) throw errorAlCargar!;
    return url = 'https://storage.test/perfiles/$nombreArchivo';
  }

  @override
  Future<void> eliminar() async {
    eliminaciones++;
    if (errorAlEliminar != null) throw errorAlEliminar!;
    url = null;
  }
}
