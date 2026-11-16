import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/notificaciones_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/notificacion.dart';

ApiClient _api(MockClient cliente) => ApiClient(
  tokenProvider: const TokenProviderFijo('token'),
  cliente: cliente,
  baseUrl: 'http://api.test',
);

http.Response _json(Object cuerpo, {int estado = 200}) => http.Response(
  jsonEncode(cuerpo),
  estado,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test('listar pide la primera página y mapea el NotificacionDTO', () async {
    final repo = NotificacionesRepoHttp(
      _api(
        MockClient((pedido) async {
          expect(pedido.method, 'GET');
          expect(pedido.url.path, '/api/notificaciones');
          expect(pedido.url.queryParameters['pagina'], '0');
          expect(
            pedido.url.queryParameters['tamano'],
            '${NotificacionesRepoHttp.tamanoListado}',
          );
          expect(pedido.headers['Authorization'], 'Bearer token');
          return _json({
            'contenido': [
              {
                'id': 3,
                'titulo': 'Recordatorio de consulta',
                'mensaje': 'Le recordamos su consulta.',
                'fechaEnvio': '2026-11-02T13:00:00Z',
                'leida': false,
              },
              // notificación vieja: sin título
              {
                'id': 2,
                'titulo': null,
                'mensaje': 'Aviso viejo',
                'fechaEnvio': '2026-11-01T13:00:00Z',
                'leida': true,
              },
            ],
            'pagina': 0,
            'tamano': 20,
            'totalElementos': 2,
          });
        }),
      ),
    );

    final notificaciones = await repo.listar();

    expect(notificaciones.first.id, 3);
    expect(notificaciones.first.titulo, 'Recordatorio de consulta');
    expect(notificaciones.first.leida, isFalse);
    expect(notificaciones.first.fecha, DateTime.utc(2026, 11, 2, 13).toLocal());
    expect(notificaciones.last.titulo, Notificacion.tituloPorDefecto);
    expect(notificaciones.last.leida, isTrue);
  });

  test('contarNoLeidas lee la cantidad', () async {
    final repo = NotificacionesRepoHttp(
      _api(
        MockClient((pedido) async {
          expect(pedido.url.path, '/api/notificaciones/no-leidas');
          return _json({'cantidad': 4});
        }),
      ),
    );

    expect(await repo.contarNoLeidas(), 4);
  });

  test('marcarLeidas hace POST y acepta 204 sin cuerpo', () async {
    var llamadas = 0;
    final repo = NotificacionesRepoHttp(
      _api(
        MockClient((pedido) async {
          llamadas++;
          expect(pedido.method, 'POST');
          expect(pedido.url.path, '/api/notificaciones/leidas');
          return http.Response('', 204);
        }),
      ),
    );

    await repo.marcarLeidas();
    expect(llamadas, 1);
  });

  test('eliminar y eliminarTodas hacen DELETE a sus rutas', () async {
    final pedidos = <String>[];
    final repo = NotificacionesRepoHttp(
      _api(
        MockClient((pedido) async {
          pedidos.add('${pedido.method} ${pedido.url.path}');
          return http.Response('', 204);
        }),
      ),
    );

    await repo.eliminar(7);
    await repo.eliminarTodas();

    expect(pedidos, [
      'DELETE /api/notificaciones/7',
      'DELETE /api/notificaciones',
    ]);
  });

  test('una respuesta con formato inválido lanza FormatException', () async {
    final repo = NotificacionesRepoHttp(
      _api(MockClient((_) async => _json({'cantidad': 'muchas'}))),
    );

    expect(repo.contarNoLeidas(), throwsFormatException);
  });
}
