import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/especialidad_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';

void main() {
  test('lista todas las páginas de especialidades', () async {
    final paginasSolicitadas = <String?>[];
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        paginasSolicitadas.add(request.url.queryParameters['page']);
        final pagina = int.parse(request.url.queryParameters['page']!);
        final contenido = pagina == 0
            ? [
                {
                  'id': 1,
                  'nombre': 'Cardiología',
                  'descripcion': 'Atención cardíaca',
                  'requierePase': true,
                },
              ]
            : [
                {
                  'id': 2,
                  'nombre': 'Neurología',
                  'descripcion': '',
                  'requierePase': false,
                },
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

    final especialidades = await EspecialidadRepositoryHttp(api).listar();

    expect(paginasSolicitadas, ['0', '1']);
    expect(especialidades.map((item) => item.nombre), [
      'Cardiología',
      'Neurología',
    ]);
    expect(especialidades.last.requierePase, isFalse);
  });

  test('configura pase previo con el PATCH y el body del backend', () async {
    late http.Request solicitud;
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({
            'id': 42,
            'nombre': 'Neurología',
            'descripcion': '',
            'requierePase': true,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final especialidad = await EspecialidadRepositoryHttp(api)
        .configurarPasePrevio(especialidadId: 42, requierePase: true);

    expect(solicitud.method, 'PATCH');
    expect(solicitud.url.path, '/api/especialidades/42/pase-previo');
    expect(solicitud.headers['Authorization'], isNotEmpty);
    expect(jsonDecode(solicitud.body), {'requierePase': true});
    expect(especialidad.id, 42);
    expect(especialidad.requierePase, isTrue);
  });

  test('darAlta envía POST /api/especialidades con cuerpo y decodifica respuesta', () async {
    late http.Request solicitud;
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({
            'id': 10,
            'nombre': 'Traumatología',
            'descripcion': 'Lesiones óseas',
            'requierePase': false,
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final especialidad = await EspecialidadRepositoryHttp(api).darAlta(
      nombre: 'Traumatología',
      descripcion: 'Lesiones óseas',
      requierePase: false,
    );

    expect(solicitud.method, 'POST');
    expect(solicitud.url.path, '/api/especialidades');
    expect(jsonDecode(solicitud.body), {
      'nombre': 'Traumatología',
      'descripcion': 'Lesiones óseas',
      'requierePase': false,
    });
    expect(especialidad.id, 10);
    expect(especialidad.nombre, 'Traumatología');
    expect(especialidad.requierePase, isFalse);
  });
}
