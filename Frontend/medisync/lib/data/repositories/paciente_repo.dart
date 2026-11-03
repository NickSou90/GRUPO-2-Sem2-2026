import '../../domain/models/catalogos.dart';
import '../services/api_client.dart';
import '../services/sesion_actual.dart';

abstract interface class PacienteRepository {
  Future<Paciente> darAlta({
    required String cedula,
    required String nombre,
    required String apellido,
    required String email,
  });
}

class PacienteRepositoryHttp implements PacienteRepository {
  const PacienteRepositoryHttp(this._api);

  final ApiClient _api;

  @override
  Future<Paciente> darAlta({
    required String cedula,
    required String nombre,
    required String apellido,
    required String email,
  }) async {
    final respuesta = await _api.post(
      '/api/pacientes',
      cuerpo: {
        'cedula': cedula,
        'nombre': nombre,
        'apellido': apellido,
        'email': email,
      },
    );
    return Paciente.fromJson(respuesta);
  }
}

PacienteRepository crearPacienteRepository({
  ApiClient? api,
  SesionActual? sesion,
}) => PacienteRepositoryHttp(
  api ??
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
);
