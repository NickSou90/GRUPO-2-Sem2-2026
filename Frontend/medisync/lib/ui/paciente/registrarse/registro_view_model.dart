import 'package:flutter/foundation.dart';

import '../../../data/repositories/registro_paciente_repo.dart';
import '../../../data/services/api_error.dart';

class RegistroViewModel extends ChangeNotifier {
  RegistroViewModel(this._repositorio);

  final RegistroPacienteRepository _repositorio;
  bool _enviando = false;
  bool get enviando => _enviando;

  String? _mensaje;
  String? get mensaje => _mensaje;

  bool _exito = false;
  bool get exito => _exito;

  Future<void> registrar({
    required String cedula,
    required String email,
    required String password,
  }) async {
    if (_enviando) return;
    _enviando = true;
    _mensaje = null;
    _exito = false;
    notifyListeners();
    try {
      _mensaje = await _repositorio.registrar(
        cedula: cedula.trim(),
        email: email.trim(),
        password: password,
      );
      _exito = true;
    } on ApiError catch (error) {
      _mensaje = error.mensajeDeBackend;
    } on FormatException {
      _mensaje = 'El servidor devolvió una respuesta de registro inválida.';
    } finally {
      _enviando = false;
      notifyListeners();
    }
  }
}
