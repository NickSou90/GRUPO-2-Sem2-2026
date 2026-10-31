import 'package:flutter/foundation.dart';
import '../../../data/repositories/sesion_repo.dart';
import '../../../data/repositories/sesion_repo_demo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/sesion.dart';
import 'textos_iniciar_sesion.dart';

enum EstadoIniciarSesion { inactivo, ingresando, error, exito }

/// CU 1.1 — patrón obligatorio de la casa (F4 / `alta_turno_view_model.enviar`):
/// validación preventiva → estado `ingresando` → delegar en el repo →
/// banner con el `detail` en español del backend. Nada más cruza a la UI.
class IniciarSesionViewModel extends ChangeNotifier {
  IniciarSesionViewModel({this.repositorio = const SesionRepoDemo()});

  /// M2: demo por defecto (cero red). M3: la vista inyecta `SesionRepoHttp`.
  final SesionRepo repositorio;

  EstadoIniciarSesion _estado = EstadoIniciarSesion.inactivo;
  String? _banner; // mensaje EN ESPAÑOL (`detail` del backend o texto §5.1)
  Sesion? _sesion; // no-null tras el éxito → la vista guarda y navega

  EstadoIniciarSesion get estado => _estado;
  bool get ingresando => _estado == EstadoIniciarSesion.ingresando;
  String? get banner => _banner;
  Sesion? get sesion => _sesion;

  /// El mock-up esconde la alerta en la interacción siguiente (chips o
  /// reescritura): los campos la invocan en `onChanged` y los chips al llenar.
  void descartarBanner() {
    if (_banner == null) return;
    _banner = null;
    if (_estado == EstadoIniciarSesion.error) _estado = EstadoIniciarSesion.inactivo;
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
    // ---- 2. Estado ingresando (botón deshabilitado + spinner) -----------
    _estado = EstadoIniciarSesion.ingresando;
    _banner = null;
    notifyListeners();
    // ---- 3. Llamada al repositorio --------------------------------------
    try {
      _sesion = await repositorio.iniciarSesion(correo: correo, clave: clave);
      // ---- 4. Éxito (§8.2): la vista redirige según el perfil
      _estado = EstadoIniciarSesion.exito;
    } on ApiError catch (error) {
      // ---- 5. Falla (§8.3): banner con el mensaje en español del backend
      _banner = error.mensajeDeBackend;
      _estado = EstadoIniciarSesion.error;
    } finally {
      notifyListeners();
    }
  }
}
