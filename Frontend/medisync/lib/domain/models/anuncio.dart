/// Imagen o video de un anuncio (RF-06, RF-19).
class MedioAnuncio {
  const MedioAnuncio({required this.url, this.ruta, this.esVideo = false});

  final String url;

  /// Identificador del archivo dentro del anuncio; es lo que se manda para
  /// quitarlo al editar. Es nulo si el backend no lo informó.
  final String? ruta;
  final bool esVideo;

  factory MedioAnuncio.fromJson(Map<String, Object?> json) {
    final ruta = json['ruta'];
    final url = json['url'];
    final tipo = json['tipo'];
    if (ruta is! String ||
        url is! String ||
        (tipo != null && tipo is! String)) {
      throw const FormatException(
        'El servidor devolvió un archivo de anuncio con formato inválido.',
      );
    }
    return MedioAnuncio(url: url, ruta: ruta, esVideo: tipo == 'VIDEO');
  }
}

class Anuncio {
  const Anuncio({
    required this.id,
    required this.titulo,
    required this.texto,
    required this.fechaPublicacion,
    this.urlsImagenes = const [],
    this.medios = const [],
    this.autorNombre,
  });

  final int id;
  final String titulo;
  final String texto;
  final DateTime fechaPublicacion;
  final List<String> urlsImagenes;

  /// Los mismos archivos que [urlsImagenes], con su ruta y su tipo.
  final List<MedioAnuncio> medios;
  final String? autorNombre;

  factory Anuncio.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final titulo = json['titulo'];
    final texto = json['texto'];
    final urlsImagenes = json['urlsImagenes'];
    final medios = json['medios'];
    final fechaPublicacion = json['fechaPublicacion'];
    final autorNombre = json['autorNombre'];
    if (id is! num ||
        titulo is! String ||
        (texto != null && texto is! String) ||
        urlsImagenes is! List ||
        (medios != null && medios is! List) ||
        fechaPublicacion is! String ||
        (autorNombre != null && autorNombre is! String)) {
      throw const FormatException(
        'El servidor devolvió un anuncio con formato inválido.',
      );
    }

    final fecha = DateTime.tryParse(fechaPublicacion);
    if (fecha == null ||
        urlsImagenes.any((url) => url is! String) ||
        (medios is List && medios.any((medio) => medio is! Map))) {
      throw const FormatException(
        'El servidor devolvió un anuncio con formato inválido.',
      );
    }
    final urls = urlsImagenes.cast<String>();

    return Anuncio(
      id: id.toInt(),
      titulo: titulo,
      texto: texto == null ? '' : texto as String,
      fechaPublicacion: fecha,
      urlsImagenes: List.unmodifiable(urls),
      // un backend anterior a RF-19 (edición) solo manda las URLs
      medios: List.unmodifiable(
        medios is List
            ? medios.map(
                (medio) => MedioAnuncio.fromJson(
                  Map<String, Object?>.from(medio as Map),
                ),
              )
            : urls.map((url) => MedioAnuncio(url: url)),
      ),
      autorNombre: autorNombre == null ? null : autorNombre as String,
    );
  }
}
