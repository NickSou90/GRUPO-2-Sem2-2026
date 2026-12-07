import 'package:flutter/foundation.dart';
import '../../domain/models/sesion.dart';
import 'token_provider.dart';

/// Estado de la sesión iniciada (en MEMORIA; persistencia = fase futura).
/// Pasa de vacío a [Sesion] al hacer login (CU 1.1). El cierre de sesión
/// (RF-02, otro CU) suma `limpiar()` sobre ESTE mismo archivo, y el bootstrap
/// de sesión real (D-FE4) suma `restaurar(...)`: mismos mecanismos, sin drama.
class SesionActual extends ChangeNotifier {
  Sesion? _sesion;

  Sesion? get sesion => _sesion;

  // ─── Foto de perfil del usuario de la sesión ──────────────────────────
  // Vive acá para que las barras de navegación y «Mi perfil» compartan el
  // mismo valor: al subir o eliminar la foto, todas las barras se
  // actualizan. Muere con la sesión (otro usuario no la hereda).

  String? _urlFotoPerfil;
  bool _fotoPerfilConocida = false;
  Future<void>? _cargaFotoPerfil;

  /// URL firmada de la foto; `null` si no tiene o todavía no se consultó.
  String? get urlFotoPerfil => _urlFotoPerfil;

  /// `true` cuando ya se sabe si el usuario tiene foto (tenga o no).
  bool get fotoPerfilConocida => _fotoPerfilConocida;

  void guardar(Sesion sesion) {
    _sesion = sesion;
    _olvidarFotoPerfil();
    notifyListeners();
  }

  void limpiar() {
    _sesion = null;
    _olvidarFotoPerfil();
    notifyListeners();
  }

  // ─── Acciones previas al cierre de sesión ─────────────────────────────
  // Lo que necesita el token TODAVÍA válido para deshacerse en el backend
  // (p. ej. la baja del token de push) se registra acá; el cierre de sesión
  // las corre ANTES de `POST /api/auth/logout`, que revoca el token.

  final List<Future<void> Function(Sesion sesion)> _accionesAntesDeCerrar = [];

  /// Registra [accion] para que corra en [prepararCierre].
  void alCerrarSesion(Future<void> Function(Sesion sesion) accion) {
    _accionesAntesDeCerrar.add(accion);
  }

  /// Llama a [accion] cada vez que se inicia o se cierra sesión. Los demás
  /// avisos de este objeto (p. ej. la foto de perfil) no la disparan. Sirve
  /// para el estado que vive más que una sesión, como los VM del shell.
  void alCambiarDeSesion(VoidCallback accion) {
    var conocida = _sesion;
    addListener(() {
      if (identical(_sesion, conocida)) return;
      conocida = _sesion;
      accion();
    });
  }

  /// Corre las acciones registradas con la sesión actual. Ninguna falla
  /// bloquea el cierre: los errores se descartan.
  Future<void> prepararCierre() async {
    final sesion = _sesion;
    if (sesion == null) return;
    for (final accion in List.of(_accionesAntesDeCerrar)) {
      try {
        await accion(sesion);
      } catch (_) {
        // best-effort: el cierre de sesión sigue igual
      }
    }
  }

  /// La foto cambió (se subió, reemplazó o eliminó): se publica tal cual.
  void asignarFotoPerfil(String? url) {
    _urlFotoPerfil = url;
    _fotoPerfilConocida = true;
    notifyListeners();
  }

  /// Se volvió a consultar la foto (p. ej. al abrir «Mi perfil»). Cada
  /// consulta trae una URL firmada distinta de la MISMA imagen: si no
  /// cambió si hay o no foto, se conserva la URL actual para que las barras
  /// no recarguen la imagen.
  void sincronizarFotoPerfil(String? url) {
    if (_fotoPerfilConocida && (url == null) == (_urlFotoPerfil == null)) {
      return;
    }
    asignarFotoPerfil(url);
  }

  /// Consulta la foto con [obtener] si todavía no se conoce. Varias barras
  /// pueden pedirla a la vez: se hace una sola consulta. Si falla, la foto
  /// queda desconocida (se muestran las iniciales) y se reintenta la
  /// próxima vez que alguien la pida.
  Future<void> cargarFotoPerfilSiFalta(Future<String?> Function() obtener) {
    if (_fotoPerfilConocida || _sesion == null) return Future.value();
    return _cargaFotoPerfil ??= () async {
      final sesionPedida = _sesion;
      try {
        final url = await obtener();
        // si mientras tanto se cerró o cambió la sesión, la respuesta es vieja
        if (identical(sesionPedida, _sesion)) asignarFotoPerfil(url);
      } catch (_) {
        // sin foto visible no se bloquea nada: quedan las iniciales
      } finally {
        _cargaFotoPerfil = null;
      }
    }();
  }

  void _olvidarFotoPerfil() {
    _urlFotoPerfil = null;
    _fotoPerfilConocida = false;
    _cargaFotoPerfil = null;
  }
}

/// Realización del seam oficial `TokenProvider` (informe-015 §5): entrega el
/// JWT en memoria. Las vistas y repos NUNCA conocen el token: lo reciben
/// inyectado desde acá. Las pantallas de los demás CUs permutan su
/// `TokenProviderFijo` por `TokenProviderSesion(sesionActual)` en SUS PRs.
class TokenProviderSesion implements TokenProvider {
  TokenProviderSesion(this._sesionActual);

  final SesionActual _sesionActual;

  @override
  Future<String?> obtenerToken() async => _sesionActual.sesion?.tokenAcceso;
}
