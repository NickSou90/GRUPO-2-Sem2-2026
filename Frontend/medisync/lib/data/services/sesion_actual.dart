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

  void guardar(Sesion sesion) {
    _sesion = sesion;
    notifyListeners();
  }

  void limpiar() {
    _sesion = null;
    notifyListeners();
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
