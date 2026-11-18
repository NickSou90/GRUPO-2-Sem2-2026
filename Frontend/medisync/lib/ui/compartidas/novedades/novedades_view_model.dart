import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/anuncio_repo.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/anuncio.dart';
import '../../../domain/models/sesion.dart';

class NovedadesViewModel extends ChangeNotifier {
  NovedadesViewModel({SesionActual? sesion, AnuncioRepository? repositorio})
    : _sesion = sesion,
      _repositorio =
          repositorio ??
          AnuncioRepositoryHttp(
            ApiClient(
              tokenProvider: TokenProviderSesion(sesion ?? SesionActual()),
            ),
          ) {
    unawaited(cargar());
  }

  final _novedades = <Anuncio>[];
  final _procesando = <int>{};
  final SesionActual? _sesion;
  final AnuncioRepository? _repositorio;
  bool _cargando = false;
  bool _publicando = false;
  String? _error;

  List<Anuncio> get novedades => List.unmodifiable(_novedades);
  bool get cargando => _cargando;
  bool get publicando => _publicando;
  String? get error => _error;

  Future<void>? _cargaEnCurso;

  /// Pide la cartelera al backend. Si ya hay una carga en curso devuelve
  /// esa misma (las pantallas móviles recargan al entrar y al deslizar).
  Future<void> cargar() =>
      _cargaEnCurso ??= _cargar().whenComplete(() => _cargaEnCurso = null);

  Future<void> _cargar() async {
    final repositorio = _repositorio;
    if (repositorio == null) return;
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      final anuncios = await repositorio.listar();
      _novedades
        ..clear()
        ..addAll(anuncios);
    } on ApiError catch (error) {
      _error = error.mensajeDeBackend;
    } on FormatException catch (error) {
      _error = error.message;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<void> publicar({
    required String titulo,
    required String? texto,
    required List<ImagenAnuncioAdjunta> imagenes,
  }) async {
    if (_sesion?.sesion?.perfil != Perfil.FUNCIONARIO) {
      throw const ErrorSesion('Solo un funcionario puede publicar anuncios.');
    }
    final repositorio = _repositorio;
    if (repositorio == null) {
      throw const ErrorSesion('No hay una sesión activa para publicar.');
    }

    _publicando = true;
    notifyListeners();
    try {
      final anuncio = await repositorio.publicar(
        titulo: titulo.trim(),
        texto: texto,
        imagenes: imagenes,
      );
      _novedades.removeWhere((item) => item.id == anuncio.id);
      _novedades.insert(0, anuncio);
      _error = null;
    } finally {
      _publicando = false;
      notifyListeners();
    }
  }

  /// RF-19 — Edita la novedad [id] y la reemplaza en la lista.
  Future<void> editar({
    required int id,
    required String titulo,
    required String? texto,
    required List<String> rutasAEliminar,
    required List<ImagenAnuncioAdjunta> imagenesNuevas,
  }) => _procesar(id, (repositorio) async {
    final editado = await repositorio.editar(
      id: id,
      titulo: titulo.trim(),
      texto: texto,
      rutasAEliminar: rutasAEliminar,
      imagenesNuevas: imagenesNuevas,
    );
    final indice = _novedades.indexWhere((item) => item.id == id);
    if (indice >= 0) _novedades[indice] = editado;
  });

  /// RF-19 — Elimina la novedad [id] y la saca de la lista.
  Future<void> eliminar(int id) => _procesar(id, (repositorio) async {
    await repositorio.eliminar(id);
    _novedades.removeWhere((item) => item.id == id);
  });

  /// Si la novedad [id] tiene una edición o eliminación en curso.
  bool estaProcesando(int id) => _procesando.contains(id);

  Future<void> _procesar(
    int id,
    Future<void> Function(AnuncioRepository repositorio) operacion,
  ) async {
    if (_sesion?.sesion?.perfil != Perfil.FUNCIONARIO) {
      throw const ErrorSesion(
        'Solo un funcionario puede editar o eliminar anuncios.',
      );
    }
    final repositorio = _repositorio;
    if (repositorio == null) {
      throw const ErrorSesion('No hay una sesión activa.');
    }
    if (!_procesando.add(id)) return;
    notifyListeners();
    try {
      await operacion(repositorio);
    } finally {
      _procesando.remove(id);
      notifyListeners();
    }
  }
}
