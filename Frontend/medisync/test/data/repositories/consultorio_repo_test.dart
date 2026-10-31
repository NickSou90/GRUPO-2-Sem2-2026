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

    final consultorio = await ConsultorioRepositoryHttp(api).darAlta(
      numero: 204,
      piso: 2,
      ubicacion: 'Ala Oeste',
    );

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

  test('listar envía GET /api/consultorios y decodifica la lista', () async {
    late http.Request solicitud;
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({
            'contenido': [
              {'id': 1, 'numero': 101, 'piso': 1, 'ubicacion': null},
              {'id': 2, 'numero': 102, 'piso': 1, 'ubicacion': 'Frente al ascensor'},
            ],
            'totalElementos': 2,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final lista = await ConsultorioRepositoryHttp(api).listar();

    expect(solicitud.method, 'GET');
    expect(solicitud.url.path, '/api/consultorios');
    expect(lista.length, 2);
    expect(lista.first.numero, 101);
    expect(lista.last.ubicacion, 'Frente al ascensor');
  });
}

