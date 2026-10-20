import 'package:flutter/foundation.dart';

class RegistroViewModel extends ChangeNotifier {
  bool _enviado = false;

  bool get enviado => _enviado;

  void simularRegistro() {
    _enviado = true;
    notifyListeners();
  }
}
