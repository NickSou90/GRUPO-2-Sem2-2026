import 'package:flutter/foundation.dart';

import '../../../data/repositories/perfil_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../l10n/idioma_app.dart';

/// Preferencia de avisos por correo del paciente (pantalla «Preferencias»).
///
/// La lee del perfil (GET /api/usuarios/perfil) y la guarda apenas se toca
/// el interruptor, sin un botón «Guardar». Si el guardado falla, el
/// interruptor vuelve a su valor anterior y se muestra el motivo.
class PreferenciasViewModel extends ChangeNotifier {
  PreferenciasViewModel({required this.repositorio, required this.usuarioId});

  static String get textoGuardado => textosActuales.cuentaAvisosGuardado;
  static String get errorSinSesion => textosActuales.comunSesionNoIniciada;

  final PerfilRepo repositorio;

  /// Id de la sesión (`Sesion.usuarioId`); `null` si no hay sesión.
  final String? usuarioId;

  bool _cargando = true;
  bool? _notificacionesEmail;
  bool _guardando = false;
  String? _error;
  String? _exito;

  bool get cargando => _cargando;

  /// `null` mientras carga, si la carga falló o si el perfil no la trae.
  bool? get notificacionesEmail => _notificacionesEmail;
  bool get guardando => _guardando;
  String? get error => _error;
  String? get exito => _exito;

  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      final perfil = await repositorio.obtener();
      _notificacionesEmail = perfil.notificacionesEmail;
    } on ApiError catch (e) {
      _error = e.mensajeDeBackend;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<void> cambiarNotificacionesEmail(bool habilitadas) async {
    final anterior = _notificacionesEmail;
    if (_guardando || anterior == null || anterior == habilitadas) return;
    final id = usuarioId;
    _exito = null;
    if (id == null || id.isEmpty) {
      _error = errorSinSesion;
      notifyListeners();
      return;
    }
    // Se muestra el valor nuevo mientras se guarda.
    _notificacionesEmail = habilitadas;
    _guardando = true;
    _error = null;
    notifyListeners();
    try {
      final perfil = await repositorio.editarNotificacionesEmail(
        usuarioId: id,
        habilitadas: habilitadas,
      );
      _notificacionesEmail = perfil.notificacionesEmail ?? habilitadas;
      _exito = textoGuardado;
    } on ApiError catch (e) {
      _notificacionesEmail = anterior;
      _error = e.mensajeDeBackend;
    } finally {
      _guardando = false;
      notifyListeners();
    }
  }
}
