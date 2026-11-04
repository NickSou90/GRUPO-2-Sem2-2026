import 'dart:typed_data';

import '../../domain/models/anuncio.dart';
import '../services/api_client.dart';

typedef ImagenAnuncioAdjunta = ({String nombreArchivo, Uint8List bytes});

abstract interface class AnuncioRepository {
  Future<List<Anuncio>> listar();

  Future<Anuncio> publicar({
    required String titulo,
    required String? texto,
    required List<ImagenAnuncioAdjunta> imagenes,
  });
}

class AnuncioRepositoryHttp implements AnuncioRepository {
  const AnuncioRepositoryHttp(this._api);

  final ApiClient _api;

  @override
  Future<List<Anuncio>> listar() async {
    const tamanoPagina = 100;
    final anuncios = <Anuncio>[];
    var pagina = 0;
    var totalElementos = 0;

    do {
      final respuesta = await _api.get(
        '/api/anuncios',
        query: {'pagina': '$pagina', 'tamano': '$tamanoPagina'},
        sinToken: true,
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
          'El servidor devolvió un listado de anuncios inválido.',
        );
      }

      totalElementos = total.toInt();
      for (final elemento in contenido) {
        if (elemento is! Map) {
          throw const FormatException(
            'El servidor devolvió un anuncio inválido.',
          );
        }
        anuncios.add(Anuncio.fromJson(Map<String, Object?>.from(elemento)));
      }
      if (contenido.isEmpty && anuncios.length < totalElementos) {
        throw const FormatException(
          'El servidor no pudo completar el listado de anuncios.',
        );
      }
      pagina++;
    } while (anuncios.length < totalElementos);

    return List.unmodifiable(anuncios);
  }

  @override
  Future<Anuncio> publicar({
    required String titulo,
    required String? texto,
    required List<ImagenAnuncioAdjunta> imagenes,
  }) async {
    final respuesta = await _api.postMultipartForm(
      '/api/anuncios',
      campos: {
        'titulo': titulo,
        if (texto != null && texto.trim().isNotEmpty) 'texto': texto.trim(),
      },
      archivos: [
        for (final imagen in imagenes)
          MultipartFormFile(
            nombreCampo: 'imagenes',
            nombreArchivo: imagen.nombreArchivo,
            bytes: imagen.bytes,
          ),
      ],
    );
    return Anuncio.fromJson(respuesta);
  }
}
