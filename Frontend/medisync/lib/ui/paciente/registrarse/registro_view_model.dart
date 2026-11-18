import 'package:flutter/foundation.dart';

import '../../../data/repositories/registro_paciente_repo.dart';
import '../../../data/services/api_error.dart';

class RegistroViewModel extends ChangeNotifier {
  RegistroViewModel({required this.repositorio});

  final RegistroPacienteRepository repositorio;
  bool _enviado = false;
  bool _enviando = false;
  bool _descartado = false;
  String? _error;

  bool get enviado => _enviado;
  bool get enviando => _enviando;
  String? get error => _error;

  Future<void> registrar({
    required String ci,
    required String correo,
    required String clave,
  }) async {
    if (_enviando || _enviado || _descartado) return;
    _enviando = true;
    _error = null;
    notifyListeners();
    try {
      await repositorio.registrar(
        cedula: ci.trim(),
        email: correo.trim(),
        password: clave,
      );
      _enviado = true;
    } on ErrorConexion {
      _error =
          'No pudimos confirmar el registro. Verifique su conexión. '
          'Si el problema continúa, contacte a atención al usuario.';
    } on ApiError catch (error) {
      _error = error.mensajeDeBackend;
    } on Exception {
      _error =
          'No pudimos completar el registro. Contacte a atención al usuario.';
    } finally {
      _enviando = false;
      if (!_descartado) notifyListeners();
    }
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}
