class Anuncio {
  const Anuncio({
    required this.id,
    required this.titulo,
    required this.texto,
    required this.fechaPublicacion,
  });

  final int id;
  final String titulo;
  final String texto;
  final DateTime fechaPublicacion;
}
