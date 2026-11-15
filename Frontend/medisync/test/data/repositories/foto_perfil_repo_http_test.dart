import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/foto_perfil_repo_http.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';

const _urlBase = 'http://backend.local';
const _ruta = '$_urlBase/api/usuarios/perfil/foto';

http.Response _json(Object cuerpo, [int status = 200]) => http.Response(
  jsonEncode(cuerpo),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

FotoPerfilRepoHttp _repo(MockClient cliente) => FotoPerfilRepoHttp(
  api: ApiClient(
    tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
    baseUrl: _urlBase,
    cliente: cliente,
  ),
);

void main() {
  test('obtenerUrl hace GET autenticado y devuelve la URL firmada', () async {
    late http.Request recibida;
    final url = await _repo(
      MockClient((request) async {
        recibida = request;
        return _json({'url': 'https://storage/firmada'});
      }),
    ).obtenerUrl();

    expect(recibida.method, 'GET');
    expect(recibida.url.toString(), _ruta);
    expect(recibida.headers['Authorization'], 'Bearer jwt-de-prueba');
    expect(url, 'https://storage/firmada');
  });

  test('obtenerUrl: url nula o vacía significa «sin foto»', () async {
    expect(
      await _repo(MockClient((_) async => _json({'url': null}))).obtenerUrl(),
      isNull,
    );
    expect(
      await _repo(MockClient((_) async => _json({'url': ' '}))).obtenerUrl(),
      isNull,
    );
  });

  test(
    'cargar hace PUT multipart con la parte «foto» y su Content-Type real',
    () async {
      late http.Request recibida;
      final url =
          await _repo(
            MockClient((request) async {
              recibida = request;
              return _json({'url': 'https://storage/nueva'});
            }),
          ).cargar(
            nombreArchivo: 'yo.png',
            bytes: Uint8List.fromList([1, 2, 3]),
            tipoContenido: 'image/png',
          );

      expect(recibida.method, 'PUT');
      expect(recibida.url.toString(), _ruta);
      expect(recibida.headers['Authorization'], 'Bearer jwt-de-prueba');
      expect(
        recibida.headers['content-type'],
        startsWith('multipart/form-data'),
      );
      final cuerpo = latin1.decode(recibida.bodyBytes);
      expect(cuerpo, contains('name="foto"; filename="yo.png"'));
      expect(cuerpo, contains('content-type: image/png'));
      expect(url, 'https://storage/nueva');
    },
  );

  test('cargar traduce el 400 del backend con su detail', () async {
    final repo = _repo(
      MockClient(
        (_) async =>
            _json({'detail': 'La foto de perfil puede pesar hasta 2 MB.'}, 400),
      ),
    );

    await expectLater(
      repo.cargar(
        nombreArchivo: 'x.jpg',
        bytes: Uint8List.fromList([1]),
        tipoContenido: 'image/jpeg',
      ),
      throwsA(
        isA<ErrorDatosInvalidos>().having(
          (e) => e.mensajeDeBackend,
          'mensaje',
          'La foto de perfil puede pesar hasta 2 MB.',
        ),
      ),
    );
  });

  test('eliminar hace DELETE y acepta el 204 sin cuerpo', () async {
    late http.Request recibida;
    await _repo(
      MockClient((request) async {
        recibida = request;
        return http.Response('', 204);
      }),
    ).eliminar();

    expect(recibida.method, 'DELETE');
    expect(recibida.url.toString(), _ruta);
  });
}
