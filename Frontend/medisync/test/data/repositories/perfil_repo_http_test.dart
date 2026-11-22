import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/perfil_repo_http.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/datos_perfil.dart';

const _urlBase = 'http://backend.local';

const _perfilJson = {
  'nombre': 'Ana',
  'apellido': 'Prueba',
  'email': 'ana@dominio.com',
  'telefono': '099',
  'domicilio': 'Calle 1',
  'genero': 'FEMENINO',
};

http.Response _json(Object cuerpo, [int status = 200]) => http.Response(
  jsonEncode(cuerpo),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

PerfilRepoHttp _repo(MockClient cliente) => PerfilRepoHttp(
  api: ApiClient(
    tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
    baseUrl: _urlBase,
    cliente: cliente,
  ),
);

void main() {
  test('obtener hace GET autenticado a /api/usuarios/perfil', () async {
    late http.Request recibida;
    final perfil = await _repo(
      MockClient((request) async {
        recibida = request;
        return _json(_perfilJson);
      }),
    ).obtener();

    expect(recibida.method, 'GET');
    expect(recibida.url.toString(), '$_urlBase/api/usuarios/perfil');
    expect(recibida.headers['Authorization'], 'Bearer jwt-de-prueba');
    expect(perfil.genero, Genero.FEMENINO);
  });

  test('editar hace PUT con las claves de EditarPerfilRequest', () async {
    late http.Request recibida;
    await _repo(
      MockClient((request) async {
        recibida = request;
        return _json(_perfilJson);
      }),
    ).editar(
      usuarioId: '42',
      telefono: ' 098 ',
      domicilio: 'Av. 2',
      genero: Genero.OTRO,
    );

    expect(recibida.method, 'PUT');
    expect(recibida.url.toString(), '$_urlBase/api/usuarios/42');
    expect(jsonDecode(recibida.body), {
      'telefono': '098',
      'domicilio': 'Av. 2',
      'genero': 'OTRO',
    });
  });

  test('respuesta malformada → ErrorServidor', () async {
    await expectLater(
      _repo(MockClient((_) async => _json({'nombre': 'Ana'}))).obtener(),
      throwsA(isA<ErrorServidor>()),
    );
  });

  for (final habilitada in [false, true]) {
    test('guarda solo notificacionesEmail=$habilitada', () async {
      late http.Request recibida;
      final repo = _repo(
        MockClient((request) async {
          recibida = request;
          return _json({..._perfilJson, 'notificacionesEmail': habilitada});
        }),
      );

      final perfil = await repo.editarNotificacionesEmail(
        usuarioId: '42',
        habilitadas: habilitada,
      );

      // Solo la preferencia: el backend conserva el resto del perfil.
      expect(recibida.method, 'PUT');
      expect(recibida.url.path, endsWith('/api/usuarios/42'));
      expect(jsonDecode(recibida.body), {'notificacionesEmail': habilitada});
      expect(perfil.notificacionesEmail, habilitada);
      expect((await repo.obtener()).notificacionesEmail, habilitada);
    });
  }

  test('un perfil anterior o de otro rol no inventa una preferencia', () async {
    final perfil = await _repo(MockClient((_) async => _json(_perfilJson)))
        .obtener();
    expect(perfil.notificacionesEmail, isNull);
  });

  test('rechaza una preferencia de correo con tipo incorrecto', () async {
    await expectLater(
      _repo(
        MockClient(
          (_) async => _json({..._perfilJson, 'notificacionesEmail': 'false'}),
        ),
      ).obtener(),
      throwsA(isA<ErrorServidor>()),
    );
  });
}
