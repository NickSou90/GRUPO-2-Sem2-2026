import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/contacto_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';

const _urlBase = 'http://backend.local';

ContactoRepoHttp _repoCon(http.Client cliente) => ContactoRepoHttp(
  api: ApiClient(
    tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
    baseUrl: _urlBase,
    cliente: cliente,
  ),
);

void main() {
  test(
    'envía POST /api/contacto sin token con el cuerpo de ContactoRequest',
    () async {
      late http.Request recibida;
      final repo = _repoCon(
        MockClient((request) async {
          recibida = request;
          return http.Response('', 204);
        }),
      );

      await repo.enviar(
        nombre: ' Ana Pérez ',
        correo: ' ana@correo.com ',
        mensaje: ' Hola ',
      );

      expect(recibida.method, 'POST');
      expect(recibida.url.toString(), '$_urlBase/api/contacto');
      expect(recibida.headers.containsKey('Authorization'), isFalse);
      expect(jsonDecode(recibida.body), {
        'nombre': 'Ana Pérez',
        'email': 'ana@correo.com',
        'mensaje': 'Hola',
      });
    },
  );

  test(
    'el límite de mensajes (429) llega con el mensaje del backend',
    () async {
      final repo = _repoCon(
        MockClient(
          (_) async => http.Response(
            jsonEncode({
              'status': 429,
              'detail': 'Se enviaron demasiados mensajes. Inténtelo de nuevo más tarde.',
            }),
            429,
            headers: {
              'content-type': 'application/problem+json; charset=utf-8',
            },
          ),
        ),
      );

      await expectLater(
        repo.enviar(nombre: 'Ana', correo: 'ana@correo.com', mensaje: 'Hola'),
        throwsA(
          isA<ErrorDatosInvalidos>().having(
            (e) => e.mensajeDeBackend,
            'mensaje',
            'Se enviaron demasiados mensajes. Inténtelo de nuevo más tarde.',
          ),
        ),
      );
    },
  );
}
