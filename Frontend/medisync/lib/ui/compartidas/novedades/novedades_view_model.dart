import 'package:flutter/foundation.dart';

import '../../../domain/models/anuncio.dart';

class NovedadesViewModel extends ChangeNotifier {
  final _novedades = <Anuncio>[];
  int _siguienteId = 1;

  List<Anuncio> get novedades => List.unmodifiable(_novedades);

  void crear(String titulo, String texto) {
    _novedades.insert(
      0,
      Anuncio(
        id: _siguienteId++,
        titulo: titulo.trim(),
        texto: texto.trim(),
        fechaPublicacion: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void editar(Anuncio novedad, String titulo, String texto) {
    final indice = _novedades.indexWhere((item) => item.id == novedad.id);
    if (indice < 0) return;
    _novedades[indice] = Anuncio(
      id: novedad.id,
      titulo: titulo.trim(),
      texto: texto.trim(),
      fechaPublicacion: novedad.fechaPublicacion,
    );
    notifyListeners();
  }

  void eliminar(Anuncio novedad) {
    _novedades.removeWhere((item) => item.id == novedad.id);
    notifyListeners();
  }
}
