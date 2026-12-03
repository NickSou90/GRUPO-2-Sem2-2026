import 'package:flutter/foundation.dart';

import '../../../data/repositories/sesion_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/sesion.dart';
import 'textos_iniciar_sesion.dart';

enum EstadoIniciarSesion { inactivo, ingresando, error, exito }

/// CU 1.1 — patrón obligatorio de la casa (F4 / `alta_turno_view_model.enviar`):
/// validación preventiva → estado `ingresando` → delegar en el repo →
/// banner con el `detail` en español del backend. Nada más cruza a la UI.
class IniciarSesionViewModel extends ChangeNotifier {
  IniciarSesionViewModel({
    required this.repositorio,
    this.perfilesPermitidos,
    String? mensajePerfilNoPermitido,
    this.revocarSesionRechazada,
  }) : _mensajePropio = mensajePerfilNoPermitido;

  final SesionRepo repositorio;

  /// Perfiles que pueden ingresar por esta pantalla; `null` = todos (web).
  /// El login móvil lo restringe a PACIENTE: otro perfil queda en error con
  /// [mensajePerfilNoPermitido] y su sesión NO se expone a la vista.
  final Set<Perfil>? perfilesPermitidos;
  final String? _mensajePropio;

  /// Sin valor propio, el texto por defecto en el idioma en uso.
  String get mensajePerfilNoPermitido =>
      _mensajePropio ?? TextosIniciarSesion.bannerPerfilNoPermitido;

  /// Cierre best-effort de la sesión que el backend ya abrió para un perfil
  /// rechazado (sus errores se ignoran: el rechazo en la UI ya ocurrió).
  final Future<void> Function(Sesion sesion)? revocarSesionRechazada;

  EstadoIniciarSesion _estado = EstadoIniciarSesion.inactivo;
  String? _banner; // mensaje EN ESPAÑOL (`detail` del backend o texto §5.1)
  Sesion? _sesion; // no-null tras el éxito → la vista guarda y navega

  // ---- Verificación en dos pasos: el segundo llamado repite las credenciales,
  // que quedan SOLO en memoria mientras dura el paso del código.
  String? _correoIngresado;
  String? _claveIngresada;
  String? _correoDelCodigo; // no-null → la vista muestra el paso del código
  String? _aviso; // informativo (p. ej. «código reenviado»)

  EstadoIniciarSesion get estado => _estado;
  bool get ingresando => _estado == EstadoIniciarSesion.ingresando;
  String? get banner => _banner;
  Sesion? get sesion => _sesion;

  /// `true` mientras se espera el código enviado por correo.
  bool get esperandoCodigo => _correoDelCodigo != null;

  /// Correo (parcialmente oculto) al que se envió el código.
  String? get correoDelCodigo => _correoDelCodigo;

  String? get aviso => _aviso;

  static final RegExp _patronCodigo = RegExp(r'^\d{6}$');

  /// El mock-up esconde la alerta en la interacción siguiente (chips o
  /// reescritura): los campos la invocan en `onChanged` y los chips al llenar.
  void descartarBanner() {
    if (_banner == null) {
      return;
    }
    _banner = null;
    if (_estado == EstadoIniciarSesion.error) {
      _estado = EstadoIniciarSesion.inactivo;
    }
    notifyListeners();
  }

  Future<void> ingresar({required String correo, required String clave}) async {
    // ---- 1. Validación preventiva (ni un byte a la red) -----------------
    if (correo.trim().isEmpty || clave.isEmpty) {
      _banner = TextosIniciarSesion.bannerValidacion;
      _estado = EstadoIniciarSesion.error;
      notifyListeners();
      return;
    }
    _correoIngresado = correo;
    _claveIngresada = clave;
    await _solicitarSesion();
  }

  /// Segundo paso: repite el login con el código recibido por correo.
  Future<void> verificarCodigo(String codigo) async {
    final limpio = codigo.trim();
    if (!_patronCodigo.hasMatch(limpio)) {
      _banner = TextosIniciarSesion.validacionCodigo;
      _aviso = null;
      _estado = EstadoIniciarSesion.error;
      notifyListeners();
      return;
    }
    await _solicitarSesion(codigo: limpio);
  }

  /// Pide otro código: es el mismo login sin código (el backend manda uno
  /// nuevo y el anterior deja de valer).
  Future<void> reenviarCodigo() => _solicitarSesion(reenvio: true);

  /// «Volver»: abandona el paso del código y olvida la contraseña.
  void volverAlFormulario() {
    _correoDelCodigo = null;
    _claveIngresada = null;
    _banner = null;
    _aviso = null;
    _estado = EstadoIniciarSesion.inactivo;
    notifyListeners();
  }

  Future<void> _solicitarSesion({String? codigo, bool reenvio = false}) async {
    final correo = _correoIngresado;
    final clave = _claveIngresada;
    if (correo == null || clave == null) return;
    // ---- 2. Estado ingresando (botón deshabilitado + spinner) -----------
    _estado = EstadoIniciarSesion.ingresando;
    _banner = null;
    _aviso = null;
    notifyListeners();
    // ---- 3. Llamada al repositorio --------------------------------------
    try {
      final sesion = await repositorio.iniciarSesion(
        correo: correo,
        clave: clave,
        codigo: codigo,
      );
      _correoDelCodigo = null;
      _claveIngresada = null;
      final permitidos = perfilesPermitidos;
      if (permitidos != null && !permitidos.contains(sesion.perfil)) {
        // ---- 4b. Perfil no habilitado en esta pantalla (login móvil)
        _sesion = null;
        _banner = mensajePerfilNoPermitido;
        _estado = EstadoIniciarSesion.error;
        _revocar(sesion);
        return;
      }
      _sesion = sesion;
      // ---- 4. Éxito (§8.2): la vista redirige según el perfil
      _estado = EstadoIniciarSesion.exito;
    } on CodigoVerificacionRequerido catch (pedido) {
      // ---- 4c. Verificación en dos pasos: el código salió por correo
      _correoDelCodigo = pedido.correo;
      _estado = EstadoIniciarSesion.inactivo;
      if (reenvio) _aviso = TextosIniciarSesion.codigoReenviado;
    } on ApiError catch (error) {
      // ---- 5. Falla (§8.3): banner con el mensaje en español del backend
      _banner = error.mensajeDeBackend;
      _estado = EstadoIniciarSesion.error;
    } finally {
      notifyListeners();
    }
  }

  void _revocar(Sesion sesion) {
    final revocar = revocarSesionRechazada;
    if (revocar == null) return;
    revocar(sesion).catchError((Object _) {});
  }
}
