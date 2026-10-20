import 'package:flutter/foundation.dart';

class IniciarSesionViewModel extends ChangeNotifier {
  bool _enviado = false;

  bool get enviado => _enviado;

  void simularIngreso() {
    _enviado = true;
    notifyListeners();
  }
}
