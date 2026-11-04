import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/consultorio_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';

void main() {
  test(
    'lista todas las páginas de consultorios y decodifica sus campos',
    () async {
      final paginasSolicitadas = <String?>[];
      final api = ApiClient(
        tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
        baseUrl: 'http://backend.local',
        cliente: MockClient((request) async {
          paginasSolicitadas.add(request.url.queryParameters['page']);
          expect(request.url.path, '/api/consultorios');
          expect(request.headers['Authorization'], startsWith('Bearer '));
          final pagina = int.parse(request.url.queryParameters['page']!);
          final contenido = pagina == 0
              ? [
                  {
                    'id': 42,
                    'numero': 101,
                    'piso': 1,
                    'ubicacion': 'Ala norte',
                  },
                ]
              : [
                  {'id': 43, 'numero': 202, 'piso': 2, 'ubicacion': ''},
                ];
          return http.Response(
            jsonEncode({
              'contenido': contenido,
              'pagina': pagina,
              'tamano': 100,
              'totalElementos': 2,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final consultorios = await ConsultorioRepositoryHttp(api).listar();

      expect(paginasSolicitadas, ['0', '1']);
      expect(consultorios.map((item) => item.id), [42, 43]);
      expect(consultorios.first.numero, 101);
      expect(consultorios.first.piso, 1);
      expect(consultorios.first.ubicacion, 'Ala norte');
    },
  );
}
