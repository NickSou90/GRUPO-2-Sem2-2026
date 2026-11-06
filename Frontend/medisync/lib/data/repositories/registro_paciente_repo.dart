import '../services/api_client.dart';
import '../services/api_error.dart';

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
      '/api/usuarios/registro-paciente',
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
      throw const ErrorServidor(
        'No pudimos confirmar el registro. Contactá a atención al usuario antes de volver a intentarlo.',
      );
    }
    return 'Registro completado para $nombre $apellido ($correo).';
  }
}
