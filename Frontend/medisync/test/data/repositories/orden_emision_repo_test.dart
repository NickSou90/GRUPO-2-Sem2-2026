import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/orden_emision_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';

void main() {
  test('busca reservas por ID, paciente, cédula y médico', () async {
    late http.Request solicitud;
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({
            'contenido': [
              {
                'identificador': 73,
                'numero': 2,
                'fecha': '2026-10-28',
                'hora': '10:30:00',
                'paciente': 'Romina Oliveira',
                'cedula': '48219342',
                'especialidad': 'Terapia',
                'medico': 'Orlando Fernández',
                'consultorio': 'Consultorio 3',
                'estado': 'RESERVADO',
              },
            ],
            'pagina': 0,
            'tamano': 50,
            'totalElementos': 1,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final pagina = await OrdenEmisionRepositoryHttp(api).buscarReservas(
      nombre: 'Romina',
      cedula: '48219342',
      medico: 'Orlando',
      identificador: 73,
      pagina: 0,
    );

    expect(solicitud.method, 'GET');
    expect(solicitud.url.path, '/api/reservas/pendientes-emision');
    expect(solicitud.url.queryParameters['nombre'], 'Romina');
    expect(solicitud.url.queryParameters['cedula'], '48219342');
    expect(solicitud.url.queryParameters['medico'], 'Orlando');
    expect(solicitud.url.queryParameters['identificador'], '73');
    expect(pagina.totalElementos, 1);
    expect(pagina.reservas.single.paciente, 'Romina Oliveira');
    expect(pagina.reservas.single.identificador, 73);
  });

  test('emite una reserva y decodifica el PDF base64', () async {
    late http.Request solicitud;
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({
            'reserva': {'id': 73},
            'nombreArchivo': 'orden-73.pdf',
            'pdf': base64Encode([37, 80, 68, 70]),
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final orden = await OrdenEmisionRepositoryHttp(api).emitir(73);

    expect(solicitud.method, 'POST');
    expect(solicitud.url.path, '/api/reservas/73/emitir');
    expect(orden.reservaId, 73);
    expect(orden.nombreArchivo, 'orden-73.pdf');
    expect(orden.pdf, [37, 80, 68, 70]);
  });
}
