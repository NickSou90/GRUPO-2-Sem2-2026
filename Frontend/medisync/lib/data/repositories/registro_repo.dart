import '../services/api_client.dart';
import '../services/api_error.dart';
import '../services/token_provider.dart';

class RegistroRepo {
  RegistroRepo({ApiClient? api})
    : _api = api ?? ApiClient(tokenProvider: const TokenProviderAnonimo());

  final ApiClient _api;

  Future<void> registrar({
    required String ci,
    required String correo,
    required String clave,
  }) async {
    final respuesta = await _api.post(
      '/api/usuarios/registro-paciente',
      sinToken: true,
      cuerpo: {'ci': ci.trim(), 'email': correo.trim(), 'password': clave},
    );
    final usuarioId = respuesta['usuarioId'];
    if (usuarioId is! int || usuarioId <= 0) {
      throw const ErrorServidor(
        'No pudimos confirmar el registro. Contactá a atención al usuario antes de volver a intentarlo.',
      );
    }
  }
}
