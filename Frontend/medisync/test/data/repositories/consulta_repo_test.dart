import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/consulta_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';

void main() {
  test('registrarConsulta envía POST /api/consultas con cuerpo y decodifica 201', () async {
    late http.Request solicitud;
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({
            'id': 10,
            'pacienteId': 4,
            'medicoId': 2,
            'especialidadId': 1,
            'fecha': '2026-10-31',
            'motivoConsulta': 'Fiebre persistente',
            'diagnostico': 'Gripe estacional',
            'tratamientoIndicado': 'Antitérmicos cada 8 horas',
            'instruccionesSeguimiento': 'Reconsultar ante dificultad respiratoria',
            'otrosDatos': 'Alergia a la penicilina',
            'realizada': true,
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final consulta = await ConsultaRepositoryHttp(api).registrarConsulta(
      cedulaPaciente: '49876543',
      idReserva: 28,
      motivoConsulta: 'Fiebre persistente',
      diagnostico: 'Gripe estacional',
      tratamientoIndicado: 'Antitérmicos cada 8 horas',
      instruccionesSeguimiento: 'Reconsultar ante dificultad respiratoria',
      otrosDatos: 'Alergia a la penicilina',
    );

    expect(solicitud.method, 'POST');
    expect(solicitud.url.path, '/api/consultas');
    expect(jsonDecode(solicitud.body), {
      'cedulaPaciente': '49876543',
      'idReserva': 28,
      'motivoConsulta': 'Fiebre persistente',
      'diagnostico': 'Gripe estacional',
      'tratamientoIndicado': 'Antitérmicos cada 8 horas',
      'instruccionesSeguimiento': 'Reconsultar ante dificultad respiratoria',
      'otrosDatos': 'Alergia a la penicilina',
    });
    expect(consulta.id, 10);
    expect(consulta.pacienteId, 4);
    expect(consulta.diagnostico, 'Gripe estacional');
    expect(consulta.otrosDatos, 'Alergia a la penicilina');
  });

  test('registrarConsulta omite otrosDatos cuando es null', () async {
    late http.Request solicitud;
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({
            'id': 11,
            'pacienteId': 5,
            'medicoId': 2,
            'especialidadId': 1,
            'fecha': '2026-10-31',
            'motivoConsulta': 'Control de rutina',
            'diagnostico': 'Normal',
            'tratamientoIndicado': 'Ninguno',
            'instruccionesSeguimiento': 'Control en 1 año',
            'otrosDatos': null,
            'realizada': true,
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final consulta = await ConsultaRepositoryHttp(api).registrarConsulta(
      cedulaPaciente: '49876543',
      idReserva: 30,
      motivoConsulta: 'Control de rutina',
      diagnostico: 'Normal',
      tratamientoIndicado: 'Ninguno',
      instruccionesSeguimiento: 'Control en 1 año',
      otrosDatos: null,
    );

    final body = jsonDecode(solicitud.body) as Map<String, dynamic>;
    expect(body.containsKey('otrosDatos'), isFalse);
    expect(consulta.id, 11);
    expect(consulta.otrosDatos, isNull);
  });
}

