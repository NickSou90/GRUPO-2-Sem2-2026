import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/registro_repo.dart';
import 'package:medisync/data/repositories/sesion_repo.dart';
import 'package:medisync/data/repositories/sesion_repo_http.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/sesion.dart';

const _sesion = Sesion(
  tokenAcceso: 'jwt',
  tokenRefresco: null,
  usuarioId: '42',
  correo: 'paciente@example.com',
  nombreCompleto: 'Paciente Prueba',
  perfil: Perfil.PACIENTE,
);

/// Login falso: registra con qué se llamó y devuelve la sesión o falla.
class _SesionRepoFalso implements SesionRepo {
  _SesionRepoFalso({this.error});

  final ApiError? error;
  final llamadas = <(String, String)>[];

  @override
  Future<Sesion> iniciarSesion({
    required String correo,
    required String clave,
    String? codigo,
  }) async {
    llamadas.add((correo, clave));
    if (error != null) throw error!;
    return _sesion;
  }

  @override
  Future<void> cerrarSesion() async {}
}

ApiClient _api(MockClient cliente) =>
    ApiClient(tokenProvider: const TokenProviderAnonimo(), cliente: cliente);

http.Response _registroOk() => http.Response(
  jsonEncode({
    'usuarioId': 42,
    'nombre': 'Paciente',
    'apellido': 'Prueba',
    'email': 'paciente@example.com',
  }),
  201,
);

void main() {
  test(
    'registra con la cédula sin puntos ni guion y después inicia sesión',
    () async {
      final cliente = MockClient((peticion) async {
        expect(peticion.url.path, '/api/pacientes/registro');
        expect(peticion.headers.containsKey('Authorization'), isFalse);
        expect(jsonDecode(peticion.body), {
          'ci': '12345678',
          'email': 'paciente@example.com',
          'password': ' clave-segura ',
          'aceptaPrivacidad': true,
        });
        return _registroOk();
      });
      addTearDown(cliente.close);
      final login = _SesionRepoFalso();
      final repo = RegistroRepoHttp(sesion: login, api: _api(cliente));

      final sesion = await repo.registrarPaciente(
        cedula: '1.234.567-8',
        email: ' paciente@example.com ',
        password: ' clave-segura ',
      );

      expect(sesion, _sesion);
      // Mismo correo (sin espacios) y la contraseña tal cual.
      expect(login.llamadas, [('paciente@example.com', ' clave-segura ')]);
    },
  );

  test('un error del alta (p. ej. fuera del padrón) sale tal cual y no inicia '
      'sesión', () async {
    final cliente = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'title': 'Recurso no encontrado',
          'status': 404,
          'detail': 'La cédula no corresponde a un paciente del padrón.',
        }),
        404,
        headers: {'content-type': 'application/problem+json; charset=utf-8'},
      ),
    );
    addTearDown(cliente.close);
    final login = _SesionRepoFalso();
    final repo = RegistroRepoHttp(sesion: login, api: _api(cliente));

    await expectLater(
      repo.registrarPaciente(
        cedula: '12345678',
        email: 'paciente@example.com',
        password: 'clave-segura',
      ),
      throwsA(
        isA<ErrorNoEncontrado>().having(
          (e) => e.mensajeDeBackend,
          'mensaje',
          'La cédula no corresponde a un paciente del padrón.',
        ),
      ),
    );
    expect(login.llamadas, isEmpty);
  });

  test('si la cuenta se crea pero el inicio de sesión falla, avisa que entre '
      'desde «Iniciar sesión»', () async {
    final cliente = MockClient((_) async => _registroOk());
    addTearDown(cliente.close);
    final repo = RegistroRepoHttp(
      sesion: _SesionRepoFalso(error: const ErrorConexion()),
      api: _api(cliente),
    );

    await expectLater(
      repo.registrarPaciente(
        cedula: '12345678',
        email: 'paciente@example.com',
        password: 'clave-segura',
      ),
      throwsA(
        isA<ErrorServidor>().having(
          (e) => e.mensajeDeBackend,
          'mensaje',
          RegistroRepoHttp.mensajeCuentaCreadaSinSesion,
        ),
      ),
    );
  });

  for (final cuerpo in [
    '{}',
    '{"usuarioId":null}',
    '{"usuarioId":0}',
    '{"usuarioId":"42"}',
  ]) {
    test('no confirma una cuenta con respuesta inválida: $cuerpo', () async {
      final cliente = MockClient((_) async => http.Response(cuerpo, 201));
      addTearDown(cliente.close);
      final login = _SesionRepoFalso();
      final repo = RegistroRepoHttp(sesion: login, api: _api(cliente));

      await expectLater(
        repo.registrarPaciente(
          cedula: '12345678',
          email: 'paciente@example.com',
          password: 'clave-segura',
        ),
        throwsA(isA<ErrorServidor>()),
      );
      expect(login.llamadas, isEmpty);
    });
  }

  test('con el login HTTP real usa POST /api/auth/login', () async {
    final rutas = <String>[];
    final cliente = MockClient((peticion) async {
      rutas.add(peticion.url.path);
      if (peticion.url.path == '/api/pacientes/registro') return _registroOk();
      return http.Response(
        jsonEncode({
          'accessToken': 'jwt',
          'refreshToken': null,
          'usuarioId': '42',
          'email': 'paciente@example.com',
          'nombreCompleto': 'Paciente Prueba',
          'perfil': 'PACIENTE',
        }),
        200,
      );
    });
    addTearDown(cliente.close);
    final repo = RegistroRepoHttp(
      sesion: SesionRepoHttp(api: _api(cliente)),
      api: _api(cliente),
    );

    final sesion = await repo.registrarPaciente(
      cedula: '12345678',
      email: 'paciente@example.com',
      password: 'clave-segura',
    );

    expect(rutas, ['/api/pacientes/registro', '/api/auth/login']);
    expect(sesion.perfil, Perfil.PACIENTE);
  });
}
