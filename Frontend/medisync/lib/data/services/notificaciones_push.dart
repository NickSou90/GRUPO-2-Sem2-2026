import 'dart:async';

import '../../domain/models/sesion.dart';
import '../repositories/dispositivos_repo.dart';
import 'api_client.dart';
import 'sesion_actual.dart';
import 'token_provider.dart';

/// Push recibido con la app abierta (con la app cerrada o en segundo plano
/// lo muestra Android solo, porque el backend lo manda como notificación).
class MensajePush {
  const MensajePush({required this.titulo, required this.cuerpo});

  final String titulo;
  final String cuerpo;
}

/// Lo que la app necesita del servicio de push. La implementación real es
/// `ProveedorPushFirebase`; los tests usan un fake.
abstract interface class ProveedorPush {
  /// Pide el permiso de notificaciones (Android 13+). `true` si quedó dado.
  Future<bool> pedirPermiso();

  /// Token del dispositivo; `null` si no se pudo obtener.
  Future<String?> obtenerToken();

  /// Tokens nuevos que emite el servicio cuando renueva el del dispositivo.
  Stream<String> get tokenRenovado;

  /// Mensajes que llegan mientras la app está en primer plano.
  Stream<MensajePush> get mensajesEnPrimerPlano;
}

/// RF-35 / RF-16 / RF-17 en la app móvil: registra el token de push del
/// celular cuando inicia sesión un PACIENTE y lo da de baja al cerrar la
/// sesión (antes del logout, con el token de acceso todavía válido).
///
/// Todo es best-effort: si falla el permiso, el token o la red, la sesión
/// sigue igual y el paciente igual recibe la notificación en la bandeja y
/// por correo.
class NotificacionesPush {
  NotificacionesPush({
    required SesionActual sesion,
    required ProveedorPush proveedor,
    DispositivosRepo Function(Sesion sesion)? repoPara,
    void Function(MensajePush mensaje)? alRecibirEnPrimerPlano,
  // Los parámetros named no pueden ser privados (`this._x`): por eso el lint.
  })  : _sesion = sesion, // ignore: prefer_initializing_formals
        _proveedor = proveedor, // ignore: prefer_initializing_formals
        _repoPara = repoPara ?? _repoHttp,
        _alRecibir = alRecibirEnPrimerPlano;

  final SesionActual _sesion;
  final ProveedorPush _proveedor;
  final DispositivosRepo Function(Sesion sesion) _repoPara;
  final void Function(MensajePush mensaje)? _alRecibir;

  final List<StreamSubscription<Object?>> _suscripciones = [];

  /// Sesión de paciente para la que ya se pidió el registro.
  Sesion? _sesionAtendida;

  /// Token que el backend tiene registrado para la sesión actual.
  String? _tokenRegistrado;

  /// Registro en curso: el cierre de sesión lo espera para dar de baja
  /// también un token que se estaba registrando.
  Future<void>? _registroEnCurso;

  String? get tokenRegistrado => _tokenRegistrado;

  static DispositivosRepo _repoHttp(Sesion sesion) => DispositivosRepoHttp(
        ApiClient(tokenProvider: TokenProviderFijo(sesion.tokenAcceso)),
      );

  void iniciar() {
    _sesion.addListener(_alCambiarSesion);
    _sesion.alCerrarSesion(_darDeBaja);
    _suscripciones
      ..add(_proveedor.tokenRenovado.listen(_alRenovarToken))
      ..add(_proveedor.mensajesEnPrimerPlano.listen((m) => _alRecibir?.call(m)));
    _alCambiarSesion();
  }

  void dispose() {
    _sesion.removeListener(_alCambiarSesion);
    for (final suscripcion in _suscripciones) {
      suscripcion.cancel();
    }
    _suscripciones.clear();
  }

  void _alCambiarSesion() {
    final sesion = _sesion.sesion;
    if (sesion == null) {
      _sesionAtendida = null;
      _tokenRegistrado = null;
      return;
    }
    // La app móvil es solo de pacientes; los demás perfiles no tienen push.
    if (sesion.perfil != Perfil.PACIENTE) return;
    if (identical(sesion, _sesionAtendida)) return;
    _sesionAtendida = sesion;
    _registroEnCurso = _registrar(sesion);
  }

  Future<void> _registrar(Sesion sesion, {String? tokenNuevo}) async {
    try {
      if (!await _proveedor.pedirPermiso()) return;
      final token = tokenNuevo ?? await _proveedor.obtenerToken();
      if (token == null || token.isEmpty) return;
      // Si la sesión cambió mientras tanto, el token ya no es de ella.
      if (!identical(_sesion.sesion, sesion)) return;
      await _repoPara(sesion).registrar(token);
      if (identical(_sesion.sesion, sesion)) _tokenRegistrado = token;
    } catch (_) {
      // best-effort: sin push el paciente igual tiene bandeja y correo
    }
  }

  void _alRenovarToken(String token) {
    final sesion = _sesion.sesion;
    if (sesion == null || !identical(sesion, _sesionAtendida)) return;
    if (token == _tokenRegistrado) return;
    _registroEnCurso = _registrar(sesion, tokenNuevo: token);
  }

  Future<void> _darDeBaja(Sesion sesion) async {
    await _registroEnCurso;
    final token = _tokenRegistrado;
    if (token == null) return;
    _tokenRegistrado = null;
    await _repoPara(sesion).darDeBaja(token);
  }
}
