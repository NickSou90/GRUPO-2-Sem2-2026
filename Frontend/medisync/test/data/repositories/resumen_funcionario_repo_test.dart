import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/resumen_funcionario_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';

import '../../ui/funcionario/suspender_turno/fakes.dart';

ApiClient _api(MockClient cliente) => ApiClient(
  tokenProvider: const TokenProviderFijo('token'),
  cliente: cliente,
  baseUrl: 'http://api.test',
);

void main() {
  test('Cuenta consultorios y turnos por estado y lee las órdenes', () async {
    final resumen = await ResumenFuncionarioRepositoryHttp(
      _api(
        MockClient((pedido) async {
          expect(pedido.url.path, '/api/reservas/pendientes-emision');
          expect(pedido.url.queryParameters['size'], '1');
          return http.Response(
            jsonEncode({'contenido': [], 'pagina': 0, 'totalElementos': 5}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
      FakeTurnoRepo(),
    ).obtener();

    // Semilla del fake: 6 consultorios, 6 turnos habilitados y 2
    // suspendidos (uno temporal y uno permanente).
    expect(resumen.consultorios, 6);
    expect(resumen.turnosHabilitados, 6);
    expect(resumen.turnosSuspendidos, 2);
    expect(resumen.ordenesPorEmitir, 5);
  });

  test('Si falla el backend, los totales quedan en null', () async {
    final resumen = await ResumenFuncionarioRepositoryHttp(
      _api(MockClient((_) async => http.Response('error', 500))),
      FakeTurnoRepo(),
    ).obtener();

    expect(resumen.ordenesPorEmitir, isNull);
    expect(resumen.consultorios, 6);
  });
}
