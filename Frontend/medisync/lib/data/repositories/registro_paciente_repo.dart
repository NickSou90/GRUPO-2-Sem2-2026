import '../services/api_client.dart';
import '../services/api_error.dart';
import '../../l10n/idioma_app.dart';

abstract interface class RegistroPacienteRepository {
  Future<String> registrar({
    required String cedula,
    required String email,
    required String password,
  });
}

class RegistroPacienteRepositoryHttp implements RegistroPacienteRepository {
  const RegistroPacienteRepositoryHttp(this._api);

  final ApiClient _api;

  @override
  Future<String> registrar({
    required String cedula,
    required String email,
    required String password,
  }) async {
    final respuesta = await _api.post(
      '/api/pacientes/registro',
      sinToken: true,
      cuerpo: {
        'ci': cedula.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
    final usuarioId = respuesta['usuarioId'];
    final nombre = respuesta['nombre'];
    final apellido = respuesta['apellido'];
    final correo = respuesta['email'];
    if (usuarioId is! int ||
        usuarioId <= 0 ||
        nombre is! String ||
        apellido is! String ||
        correo is! String) {
      throw ErrorServidor(
        textosActuales.datRegistroSinConfirmar,
      );
    }
    return textosActuales.datRegistroCompletado(nombre, apellido, correo);
  }
}
