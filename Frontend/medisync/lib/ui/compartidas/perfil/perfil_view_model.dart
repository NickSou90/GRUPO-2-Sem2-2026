import 'package:flutter/foundation.dart';

import '../../../data/repositories/perfil_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/datos_perfil.dart';

enum EstadoCargaPerfil { cargando, listo, error }

/// RF-05 — Ver y editar los datos personales del perfil propio.
///
/// Carga y guarda los datos del perfil y la preferencia de correo.
///
/// Mismo patrón de la casa: validación preventiva → `guardando` → repo →
/// banner con el `detail` en español del backend (RNF-09).
class PerfilViewModel extends ChangeNotifier {
  PerfilViewModel({required this.repositorio, required this.usuarioId});

  static const errorSinSesion =
      'No hay una sesión iniciada. Vuelva a iniciar sesión.';
  static const textoGuardado =
      'Los datos del perfil se guardaron correctamente.';

  final PerfilRepo repositorio;

  /// Id de la sesión (`Sesion.usuarioId`); `null` si no hay sesión.
  final String? usuarioId;

  EstadoCargaPerfil _carga = EstadoCargaPerfil.cargando;
  DatosPerfil? _perfil;
  String? _errorCarga;
  bool _guardando = false;
  String? _banner;
  String? _exito;

  EstadoCargaPerfil get carga => _carga;
  DatosPerfil? get perfil => _perfil;
  String? get errorCarga => _errorCarga;
  bool get guardando => _guardando;
  String? get banner => _banner;
  String? get exito => _exito;

  Future<void> cargar() async {
    _carga = EstadoCargaPerfil.cargando;
    _errorCarga = null;
    notifyListeners();
    try {
      _perfil = await repositorio.obtener();
      _carga = EstadoCargaPerfil.listo;
    } on ApiError catch (e) {
      _errorCarga = e.mensajeDeBackend;
      _carga = EstadoCargaPerfil.error;
    } finally {
      notifyListeners();
    }
  }

  void descartarMensajes() {
    if (_banner == null && _exito == null) return;
    _banner = null;
    _exito = null;
    notifyListeners();
  }

  static String? validar({
    required String telefono,
    required String domicilio,
  }) {
    if (telefono.trim().length > DatosPerfil.largoMaximoTelefono) {
      return 'El teléfono no puede superar los '
          '${DatosPerfil.largoMaximoTelefono} caracteres.';
    }
    if (domicilio.trim().length > DatosPerfil.largoMaximoDomicilio) {
      return 'El domicilio no puede superar los '
          '${DatosPerfil.largoMaximoDomicilio} caracteres.';
    }
    return null;
  }

  /// Devuelve `true` si se guardó (la vista sincroniza sus campos).
  Future<bool> guardar({
    required String telefono,
    required String domicilio,
    Genero? genero,
    bool? notificacionesEmail,
  }) async {
    if (_guardando) return false;
    _exito = null;
    final id = usuarioId;
    final error = id == null || id.isEmpty
        ? errorSinSesion
        : validar(telefono: telefono, domicilio: domicilio);
    if (error != null) {
      _banner = error;
      notifyListeners();
      return false;
    }

    _guardando = true;
    _banner = null;
    notifyListeners();
    try {
      _perfil = await repositorio.editar(
        usuarioId: id!,
        telefono: telefono,
        domicilio: domicilio,
        genero: genero,
        notificacionesEmail: notificacionesEmail,
      );
      _exito = textoGuardado;
      return true;
    } on ApiError catch (e) {
      _banner = e.mensajeDeBackend;
      return false;
    } finally {
      _guardando = false;
      notifyListeners();
    }
  }
}
