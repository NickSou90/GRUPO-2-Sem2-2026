import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/dispositivos_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';

void main() {
  late List<http.Request> pedidos;

  DispositivosRepoHttp repoQueResponde(int status) {
    pedidos = [];
    return DispositivosRepoHttp(
      ApiClient(
        tokenProvider: const TokenProviderFijo('jwt-paciente'),
        baseUrl: 'http://backend.local',
        cliente: MockClient((p) async {
          pedidos.add(p);
          return http.Response('', status);
        }),
      ),
    );
  }

  group('DispositivosRepoHttp (token de push FCM)', () {
    test('registrar → POST /api/notificaciones/dispositivos {token}', () async {
      await repoQueResponde(204).registrar('tok-1');

      expect(pedidos, hasLength(1));
      expect(pedidos.single.method, 'POST');
      expect(pedidos.single.url.path, '/api/notificaciones/dispositivos');
      expect(pedidos.single.headers['Authorization'], 'Bearer jwt-paciente');
      expect(jsonDecode(pedidos.single.body), {'token': 'tok-1'});
    });

    test('darDeBaja → DELETE con el mismo body', () async {
      await repoQueResponde(204).darDeBaja('tok-1');

      expect(pedidos.single.method, 'DELETE');
      expect(pedidos.single.url.path, '/api/notificaciones/dispositivos');
      expect(jsonDecode(pedidos.single.body), {'token': 'tok-1'});
    });

    test('un 403 (sesión sin perfil PACIENTE) sube como ApiError', () async {
      await expectLater(
        repoQueResponde(403).registrar('tok-1'),
        throwsA(isA<ApiError>()),
      );
    });
  });
}
