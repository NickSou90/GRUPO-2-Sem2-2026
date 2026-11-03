import '../../domain/models/catalogos.dart';
import '../services/api_client.dart';
import '../services/sesion_actual.dart';

abstract interface class UsuarioRepository {
  Future<Usuario> darAlta({
    required Perfil perfil,
    required String cedula,
    required String nombre,
    required String apellido,
    required String email,
    int? especialidadId,
  });
}

class UsuarioRepositoryHttp implements UsuarioRepository {
  const UsuarioRepositoryHttp(this._api);

  final ApiClient _api;

  @override
  Future<Usuario> darAlta({
    required Perfil perfil,
    required String cedula,
    required String nombre,
    required String apellido,
    required String email,
    int? especialidadId,
  }) async {
    final perfilString = switch (perfil) {
      Perfil.medico => 'MEDICO',
      Perfil.funcionario => 'FUNCIONARIO',
      Perfil.administrador => 'ADMINISTRADOR',
      Perfil.paciente => 'PACIENTE',
    };

    final respuesta = await _api.post(
      '/api/usuarios/internos',
      cuerpo: {
        'perfil': perfilString,
        'cedula': cedula,
        'nombre': nombre,
        'apellido': apellido,
        'email': email,
        'especialidadId': ?especialidadId,
      },
    );
    return Usuario.fromJson(respuesta);
  }
}

UsuarioRepository crearUsuarioRepository({
  ApiClient? api,
  SesionActual? sesion,
}) => UsuarioRepositoryHttp(
  api ??
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
);
