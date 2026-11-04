class Anuncio {
  const Anuncio({
    required this.id,
    required this.titulo,
    required this.texto,
    required this.fechaPublicacion,
    this.urlsImagenes = const [],
    this.autorNombre,
  });

  final int id;
  final String titulo;
  final String texto;
  final DateTime fechaPublicacion;
  final List<String> urlsImagenes;
  final String? autorNombre;

  factory Anuncio.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final titulo = json['titulo'];
    final texto = json['texto'];
    final urlsImagenes = json['urlsImagenes'];
    final fechaPublicacion = json['fechaPublicacion'];
    final autorNombre = json['autorNombre'];
    if (id is! num ||
        titulo is! String ||
        (texto != null && texto is! String) ||
        urlsImagenes is! List ||
        fechaPublicacion is! String ||
        (autorNombre != null && autorNombre is! String)) {
      throw const FormatException(
        'El servidor devolvió un anuncio con formato inválido.',
      );
    }

    final fecha = DateTime.tryParse(fechaPublicacion);
    if (fecha == null || urlsImagenes.any((url) => url is! String)) {
      throw const FormatException(
        'El servidor devolvió un anuncio con formato inválido.',
      );
    }

    return Anuncio(
      id: id.toInt(),
      titulo: titulo,
      texto: texto == null ? '' : texto as String,
      fechaPublicacion: fecha,
      urlsImagenes: List.unmodifiable(urlsImagenes.cast<String>()),
      autorNombre: autorNombre == null ? null : autorNombre as String,
    );
  }
}
