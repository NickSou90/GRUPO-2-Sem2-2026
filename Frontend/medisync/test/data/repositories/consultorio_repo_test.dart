import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/consultorio_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';

void main() {
  test('darAlta envía POST /api/consultorios con número y piso y decodifica respuesta', () async {
    late http.Request solicitud;
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({
            'id': 5,
            'numero': 204,
            'piso': 2,
            'ubicacion': 'Ala Oeste',
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final consultorio = await ConsultorioRepositoryHttp(api)
        .darAlta(numero: 204, piso: 2, ubicacion: 'Ala Oeste');

    expect(solicitud.method, 'POST');
    expect(solicitud.url.path, '/api/consultorios');
    expect(jsonDecode(solicitud.body), {
      'numero': 204,
      'piso': 2,
      'ubicacion': 'Ala Oeste',
    });
    expect(consultorio.id, 5);
    expect(consultorio.numero, 204);
    expect(consultorio.piso, 2);
    expect(consultorio.ubicacion, 'Ala Oeste');
  });

  test('lista todas las páginas y decodifica sus campos', () async {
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
                {'id': 42, 'numero': 101, 'piso': 1, 'ubicacion': 'Ala norte'},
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
  });
}
