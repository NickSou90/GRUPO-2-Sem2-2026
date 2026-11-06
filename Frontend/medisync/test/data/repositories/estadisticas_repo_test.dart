import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/estadisticas_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';

void main() {
  test('consulta y combina los meses de un período entre dos años', () async {
    final aniosSolicitados = <String?>[];
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        expect(request.url.path, '/api/estadisticas/reservas-por-mes');
        expect(request.headers['Authorization'], startsWith('Bearer '));
        final anio = request.url.queryParameters['anio']!;
        aniosSolicitados.add(anio);
        final contenido = [
          for (var mes = 1; mes <= 12; mes++)
            {'mes': mes, 'cantidadReservas': mes == 12 ? 4 : 0},
        ];
        return http.Response(
          jsonEncode(contenido),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final resultado = await EstadisticasRepositoryHttp(
      api,
    ).reservasPorPeriodo(desde: DateTime(2025, 11), hasta: DateTime(2026, 2));

    expect(aniosSolicitados, ['2025', '2026']);
    expect(resultado.map((item) => (item.anio, item.mes)), [
      (2025, 11),
      (2025, 12),
      (2026, 1),
      (2026, 2),
    ]);
    expect(resultado[1].cantidadReservas, 4);
    expect(resultado.last.cantidadReservas, 0);
  });

  test('rechaza períodos invertidos sin consultar al backend', () async {
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((_) async => fail('No debía realizarse la consulta')),
    );

    await expectLater(
      EstadisticasRepositoryHttp(
        api,
      ).reservasPorPeriodo(desde: DateTime(2026, 3), hasta: DateTime(2026, 2)),
      throwsFormatException,
    );
  });
}
