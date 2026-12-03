import 'package:flutter/foundation.dart';

import '../../../data/repositories/foto_perfil_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/reglas_foto_perfil.dart';
import '../../../l10n/idioma_app.dart';

/// Qué está haciendo la foto en este momento (bloquea los botones).
enum OperacionFotoPerfil { ninguna, cargando, subiendo, eliminando }

/// Foto de perfil propia: ver, subir/cambiar y eliminar.
///
/// Lo comparten `PerfilView` (web, los cuatro roles) y `PerfilMovilView`.
/// Si la foto no se puede cargar al entrar, se muestran las iniciales sin
/// banner: no tener foto visible no impide usar el perfil.
class FotoPerfilViewModel extends ChangeNotifier {
  FotoPerfilViewModel({
    required this.repositorio,
    this.alCargar,
    this.alCambiar,
  });

  static String get textoSubida => textosActuales.fotoSubida;
  static String get textoEliminada => textosActuales.fotoEliminada;

  final FotoPerfilRepo repositorio;

  /// Se llama con la URL consultada al abrir el perfil.
  final ValueChanged<String?>? alCargar;

  /// Se llama con la URL nueva tras subir (o `null` tras eliminar), para
  /// que las barras de navegación muestren la foto actualizada.
  final ValueChanged<String?>? alCambiar;

  String? _url;
  OperacionFotoPerfil _operacion = OperacionFotoPerfil.ninguna;
  String? _error;
  String? _exito;

  /// URL firmada de la foto; `null` = sin foto (se muestran las iniciales).
  String? get url => _url;
  bool get tieneFoto => _url != null;
  OperacionFotoPerfil get operacion => _operacion;
  bool get ocupado => _operacion != OperacionFotoPerfil.ninguna;
  String? get error => _error;
  String? get exito => _exito;

  Future<void> cargar() async {
    _operacion = OperacionFotoPerfil.cargando;
    notifyListeners();
    try {
      _url = await repositorio.obtenerUrl();
      alCargar?.call(_url);
    } on ApiError {
      _url = null;
    } finally {
      _operacion = OperacionFotoPerfil.ninguna;
      notifyListeners();
    }
  }

  /// Muestra un error de la selección (p. ej. archivo de más de 2 MB
  /// detectado antes de leerlo).
  void informarError(String mensaje) {
    _error = mensaje;
    _exito = null;
    notifyListeners();
  }

  void descartarMensajes() {
    if (_error == null && _exito == null) return;
    _error = null;
    _exito = null;
    notifyListeners();
  }

  /// Valida y sube la imagen elegida. Devuelve `true` si quedó guardada.
  Future<bool> subir({
    required String nombreArchivo,
    required Uint8List bytes,
  }) async {
    if (ocupado) return false;
    final tipo = ReglasFotoPerfil.detectarTipo(bytes);
    final error =
        ReglasFotoPerfil.validarTamano(bytes.length) ??
        (tipo == null ? ReglasFotoPerfil.errorFormato : null);
    if (error != null) {
      informarError(error);
      return false;
    }

    _operacion = OperacionFotoPerfil.subiendo;
    _error = null;
    _exito = null;
    notifyListeners();
    try {
      _url = await repositorio.cargar(
        nombreArchivo: nombreArchivo,
        bytes: bytes,
        tipoContenido: tipo!,
      );
      _exito = textoSubida;
      alCambiar?.call(_url);
      return true;
    } on ApiError catch (e) {
      _error = e.mensajeDeBackend;
      return false;
    } finally {
      _operacion = OperacionFotoPerfil.ninguna;
      notifyListeners();
    }
  }

  /// Elimina la foto. Devuelve `true` si se eliminó.
  Future<bool> eliminar() async {
    if (ocupado) return false;
    _operacion = OperacionFotoPerfil.eliminando;
    _error = null;
    _exito = null;
    notifyListeners();
    try {
      await repositorio.eliminar();
      _url = null;
      _exito = textoEliminada;
      alCambiar?.call(null);
      return true;
    } on ApiError catch (e) {
      _error = e.mensajeDeBackend;
      return false;
    } finally {
      _operacion = OperacionFotoPerfil.ninguna;
      notifyListeners();
    }
  }
}
