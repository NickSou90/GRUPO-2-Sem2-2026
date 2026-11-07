import 'package:flutter/foundation.dart';

import '../../domain/models/sesion.dart';
import 'token_provider.dart';

/// Estado en memoria de la sesión iniciada, compartido por la aplicación.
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

/// Entrega al cliente HTTP el JWT de la sesión actual.
class TokenProviderSesion implements TokenProvider {
  TokenProviderSesion(this._sesionActual);

  final SesionActual _sesionActual;

  @override
  Future<String?> obtenerToken() async => _sesionActual.sesion?.tokenAcceso;
}
