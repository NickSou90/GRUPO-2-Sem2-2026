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

  /// RF-19 — Reemplaza título y texto, quita los archivos de [rutasAEliminar]
  /// (las `ruta` de [MedioAnuncio]) y agrega [imagenesNuevas].
  Future<Anuncio> editar({
    required int id,
    required String titulo,
    required String? texto,
    required List<String> rutasAEliminar,
    required List<ImagenAnuncioAdjunta> imagenesNuevas,
  });

  /// RF-19 — Elimina el anuncio completo con sus archivos.
  Future<void> eliminar(int id);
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

  @override
  Future<Anuncio> editar({
    required int id,
    required String titulo,
    required String? texto,
    required List<String> rutasAEliminar,
    required List<ImagenAnuncioAdjunta> imagenesNuevas,
  }) async {
    final respuesta = await _api.putMultipartForm(
      '/api/anuncios/$id',
      campos: {
        'titulo': titulo,
        if (texto != null && texto.trim().isNotEmpty) 'texto': texto.trim(),
        // un campo multipart no se puede repetir con este cliente: Spring
        // separa por comas un único valor de una lista (las rutas no las tienen)
        if (rutasAEliminar.isNotEmpty)
          'rutasAEliminar': rutasAEliminar.join(','),
      },
      archivos: [
        for (final imagen in imagenesNuevas)
          MultipartFormFile(
            nombreCampo: 'archivos',
            nombreArchivo: imagen.nombreArchivo,
            bytes: imagen.bytes,
          ),
      ],
    );
    return Anuncio.fromJson(respuesta);
  }

  @override
  Future<void> eliminar(int id) => _api.delete('/api/anuncios/$id');
}
