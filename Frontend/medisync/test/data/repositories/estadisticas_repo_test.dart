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

  group('porcentajes', () {
    ApiClient apiQueResponde(
      Object contenido,
      void Function(http.Request) inspeccionar,
    ) => ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        inspeccionar(request);
        return http.Response(
          jsonEncode(contenido),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    test('reservas canceladas manda el período en formato ISO', () async {
      late http.Request pedida;
      final api = apiQueResponde({
        'totalReservas': 20,
        'canceladas': 5,
      }, (request) => pedida = request);

      final resultado = await EstadisticasRepositoryHttp(api)
          .reservasCanceladas(
            desde: DateTime(2026, 1),
            hasta: DateTime(2026, 2, 28),
          );

      expect(pedida.url.path, '/api/estadisticas/reservas-canceladas');
      expect(pedida.url.queryParameters, {
        'desde': '2026-01-01',
        'hasta': '2026-02-28',
      });
      expect(resultado.canceladas, 5);
      expect(resultado.noCanceladas, 15);
    });

    test('ocupación de cupos rechaza más reservados que ofrecidos', () async {
      final api = apiQueResponde({
        'cuposOfrecidos': 10,
        'cuposReservados': 11,
      }, (_) {});

      await expectLater(
        EstadisticasRepositoryHttp(api).ocupacionCupos(
          desde: DateTime(2026, 1),
          hasta: DateTime(2026, 1, 31),
        ),
        throwsFormatException,
      );
    });

    test('uso de canales valida que las categorías sumen el total', () async {
      final api = apiQueResponde(
        {
          'totalPacientes': 10,
          'soloWeb': 3,
          'soloMovil': 2,
          'ambas': 4,
          'ninguna': 1,
        },
        (request) => expect(request.url.path, '/api/estadisticas/uso-canales'),
      );

      final uso = await EstadisticasRepositoryHttp(api).usoCanales();
      expect(uso.ambas, 4);

      final inconsistente = apiQueResponde({
        'totalPacientes': 10,
        'soloWeb': 3,
        'soloMovil': 2,
        'ambas': 4,
        'ninguna': 0,
      }, (_) {});
      await expectLater(
        EstadisticasRepositoryHttp(inconsistente).usoCanales(),
        throwsFormatException,
      );
    });
  });
}
