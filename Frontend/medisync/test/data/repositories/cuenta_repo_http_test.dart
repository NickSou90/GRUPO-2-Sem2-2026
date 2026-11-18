import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/cuenta_repo_http.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';

const _urlBase = 'http://backend.local';

CuentaRepoHttp _repoCon(http.Client cliente) => CuentaRepoHttp(
  api: ApiClient(
    tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
    baseUrl: _urlBase,
    cliente: cliente,
  ),
);

void main() {
  group('CuentaRepoHttp.cambiarPassword (RF-03)', () {
    test('envía POST autenticado con las claves de CambioPasswordRequest',
        () async {
      late http.Request recibida;
      final repo = _repoCon(
        MockClient((request) async {
          recibida = request;
          return http.Response('', 204);
        }),
      );

      await repo.cambiarPassword(claveActual: 'vieja1', claveNueva: 'nueva12');

      expect(recibida.method, 'POST');
      expect(recibida.url.toString(), '$_urlBase/api/auth/cambiar-password');
      expect(recibida.headers['Authorization'], 'Bearer jwt-de-prueba');
      expect(jsonDecode(recibida.body), {
        'passwordActual': 'vieja1',
        'passwordNueva': 'nueva12',
      });
    });

    test('propaga el detail del backend como ErrorDatosInvalidos', () async {
      final repo = _repoCon(
        MockClient(
          (_) async => http.Response(
            jsonEncode({
              'title': 'Solicitud inválida',
              'detail': 'La contraseña actual es incorrecta.',
              'status': 400,
            }),
            400,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      );

      await expectLater(
        repo.cambiarPassword(claveActual: 'mala', claveNueva: 'nueva12'),
        throwsA(
          isA<ErrorDatosInvalidos>().having(
            (e) => e.mensajeDeBackend,
            'mensajeDeBackend',
            'La contraseña actual es incorrecta.',
          ),
        ),
      );
    });
  });

  group('CuentaRepoHttp RF-04 (rutas públicas)', () {
    test('solicitarRecuperacion envía el correo sin Authorization', () async {
      late http.Request recibida;
      final repo = _repoCon(
        MockClient((request) async {
          recibida = request;
          return http.Response('', 204);
        }),
      );

      await repo.solicitarRecuperacion(correo: '  ana@dominio.com ');

      expect(recibida.url.toString(), '$_urlBase/api/auth/recuperar-password');
      expect(recibida.headers.containsKey('Authorization'), isFalse);
      expect(jsonDecode(recibida.body), {'email': 'ana@dominio.com'});
    });

    test('restablecerPassword envía token y nueva contraseña sin Authorization',
        () async {
      late http.Request recibida;
      final repo = _repoCon(
        MockClient((request) async {
          recibida = request;
          return http.Response('', 204);
        }),
      );

      await repo.restablecerPassword(token: 'tok-1', claveNueva: 'nueva12');

      expect(
        recibida.url.toString(),
        '$_urlBase/api/auth/restablecer-password',
      );
      expect(recibida.headers.containsKey('Authorization'), isFalse);
      expect(jsonDecode(recibida.body), {
        'tokenRecuperacion': 'tok-1',
        'passwordNueva': 'nueva12',
      });
    });
  });

  group('CuentaRepoHttp RF-27 (ruta pública)', () {
    test('activarCuenta envía token y contraseña sin Authorization', () async {
      late http.Request recibida;
      final repo = _repoCon(
        MockClient((request) async {
          recibida = request;
          return http.Response('', 204);
        }),
      );

      await repo.activarCuenta(token: 'act-1', claveNueva: 'nueva12');

      expect(recibida.method, 'POST');
      expect(recibida.url.toString(), '$_urlBase/api/auth/activar-cuenta');
      expect(recibida.headers.containsKey('Authorization'), isFalse);
      expect(jsonDecode(recibida.body), {
        'tokenActivacion': 'act-1',
        'passwordNueva': 'nueva12',
      });
    });
  });
}
