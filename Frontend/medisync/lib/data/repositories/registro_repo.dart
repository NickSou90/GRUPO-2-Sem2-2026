import '../services/api_client.dart';
import '../services/token_provider.dart';
import 'registro_paciente_repo.dart';

class RegistroRepo {
  RegistroRepo({ApiClient? api})
    : _repositorio = RegistroPacienteRepositoryHttp(
        api ?? ApiClient(tokenProvider: const TokenProviderAnonimo()),
      );

  final RegistroPacienteRepository _repositorio;

  Future<void> registrar({
    required String ci,
    required String correo,
    required String clave,
  }) async {
    await _repositorio.registrar(cedula: ci, email: correo, password: clave);
  }
}
