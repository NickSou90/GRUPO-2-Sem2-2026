import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/dos_pasos_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';

void main() {
  late List<http.Request> pedidos;

  DosPasosRepoHttp repoQueResponde(int status, [Map<String, Object?>? json]) {
    pedidos = [];
    return DosPasosRepoHttp(
      api: ApiClient(
        tokenProvider: const TokenProviderFijo('jwt'),
        baseUrl: 'http://backend.local',
        cliente: MockClient((p) async {
          pedidos.add(p);
          return http.Response(
            json == null ? '' : jsonEncode(json),
            status,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
  }

  group('DosPasosRepoHttp', () {
    test('estaActiva → GET /api/auth/dos-pasos', () async {
      final activa = await repoQueResponde(200, {'activo': true}).estaActiva();

      expect(activa, isTrue);
      expect(pedidos.single.method, 'GET');
      expect(pedidos.single.url.path, '/api/auth/dos-pasos');
      expect(pedidos.single.headers['Authorization'], 'Bearer jwt');
    });

    test('solicitarActivacion → POST con la contraseña, devuelve el correo',
        () async {
      final correo = await repoQueResponde(202, {
        'requiereCodigo': true,
        'correo': 'a***@dominio.com',
      }).solicitarActivacion(clave: 'clave');

      expect(correo, 'a***@dominio.com');
      expect(pedidos.single.url.path, '/api/auth/dos-pasos/solicitar-activacion');
      expect(jsonDecode(pedidos.single.body), {'password': 'clave'});
    });

    test('activar y desactivar → POST con código y contraseña', () async {
      final repo = repoQueResponde(204);
      await repo.activar(codigo: '123456');
      await repo.desactivar(clave: 'clave');

      expect(pedidos.map((p) => p.url.path), [
        '/api/auth/dos-pasos/activar',
        '/api/auth/dos-pasos/desactivar',
      ]);
      expect(jsonDecode(pedidos.first.body), {'codigo': '123456'});
      expect(jsonDecode(pedidos.last.body), {'password': 'clave'});
    });
  });
}
