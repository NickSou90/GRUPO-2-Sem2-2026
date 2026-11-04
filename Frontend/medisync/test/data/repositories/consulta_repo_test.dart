import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/consulta_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/sesion_actual.dart';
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

// ---------------------------------------------------------------------------
// Fábrica única `crearConsultaRepository`: punto de swap a TokenProviderSesion
// (mismo plan/§2 que `crearReservaRepo` — el TIPO interno del TokenProvider no
// es observable, así que la sesión se aserta por COMPORTAMIENTO observable).
// ---------------------------------------------------------------------------
group('crearConsultaRepository · el punto de swap (CU 5.1)', () {
  test('devuelve ConsultaRepositoryHttp (composición única ApiClient + '
      'TokenProvider; sin tokens define-driven)', () {
    expect(crearConsultaRepository(sesion: null), isA<ConsultaRepositoryHttp>());
  });

  test('sin sesion (null) → registrarConsulta lanza ErrorSesion al primer uso '
      '(guard del ApiClient ANTES de la red; nada de tokens falsos)', () async {
    final repo = crearConsultaRepository(sesion: null);

    expect(
      repo.registrarConsulta(
        cedulaPaciente: '49876543',
        idReserva: 1,
        motivoConsulta: 'Fiebre',
        diagnostico: 'Gripe',
        tratamientoIndicado: 'Antitérmicos',
        instruccionesSeguimiento: 'Reconsultar',
      ),
      throwsA(isA<ErrorSesion>()),
    );
  });

  test('sesion poblada pero vacía en memoria → ErrorSesion igual (el JWT '
      'llega cuando el login guarda la sesión; test de regresión del '
      'TokenProviderFijo: «API_AUTH_TOKEN» NO vuelve a colarse)', () async {
    final repo = crearConsultaRepository(sesion: SesionActual());

    expect(
      repo.registrarConsulta(
        cedulaPaciente: '49876543',
        idReserva: 1,
        motivoConsulta: 'Fiebre',
        diagnostico: 'Gripe',
        tratamientoIndicado: 'Antitérmicos',
        instruccionesSeguimiento: 'Reconsultar',
      ),
      throwsA(isA<ErrorSesion>()),
    );
  });
});
}

