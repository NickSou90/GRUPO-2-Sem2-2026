import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/consulta_repo.dart';
import 'package:medisync/data/repositories/pase_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/pase_consulta.dart';

const _json = {'content-type': 'application/json; charset=utf-8'};

ApiClient _api(Future<http.Response> Function(http.Request) responder) =>
    ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient(responder),
    );

const _neurologia = Especialidad(
  id: 4,
  nombre: 'Neurología',
  descripcion: '',
  requierePase: true,
);

Map<String, Object?> _paseJson({String tipo = 'DERIVACION'}) => {
  'id': 8,
  'especialidad': {
    'id': 4,
    'nombre': 'Neurología',
    'descripcion': null,
    'requierePase': true,
  },
  'fechaVencimiento': '2026-12-31',
  'estado': 'EN_USO',
  'tipo': tipo,
};

void main() {
  test('registrarConsulta manda los pases con su vencimiento ISO', () async {
    late http.Request solicitud;
    final api = _api((request) async {
      solicitud = request;
      return http.Response(
        jsonEncode({
          'id': 10,
          'pacienteId': 4,
          'medicoId': 2,
          'especialidadId': 1,
          'fecha': '2026-10-31',
          'motivoConsulta': 'm',
          'diagnostico': 'd',
          'tratamientoIndicado': 't',
          'instruccionesSeguimiento': 'i',
        }),
        201,
        headers: _json,
      );
    });

    await ConsultaRepositoryHttp(api).registrarConsulta(
      cedulaPaciente: '49876543',
      idReserva: 28,
      motivoConsulta: 'm',
      diagnostico: 'd',
      tratamientoIndicado: 't',
      instruccionesSeguimiento: 'i',
      pases: [
        PaseSolicitado(
          especialidad: _neurologia,
          mesesVigencia: 3,
          tipo: TipoPase.derivacion,
        ),
      ],
    );

    expect((jsonDecode(solicitud.body) as Map)['pases'], [
      {'especialidadId': 4, 'mesesVigencia': 3},
    ]);
  });

  test('listarDeConsulta y agregar usan la ruta de la consulta', () async {
    final solicitudes = <http.Request>[];
    final api = _api((request) async {
      solicitudes.add(request);
      return http.Response(
        jsonEncode([_paseJson()]),
        request.method == 'POST' ? 201 : 200,
        headers: _json,
      );
    });
    final repo = PaseRepositoryHttp(api);

    final existentes = await repo.listarDeConsulta(42);
    final despues = await repo.agregar(42, [
      PaseSolicitado(
        especialidad: _neurologia,
        mesesVigencia: 12,
        tipo: TipoPase.derivacion,
      ),
    ]);

    expect(solicitudes.map((s) => '${s.method} ${s.url.path}'), [
      'GET /api/consultas/42/pases',
      'POST /api/consultas/42/pases',
    ]);
    expect(jsonDecode(solicitudes.last.body), {
      'pases': [
        {'especialidadId': 4, 'mesesVigencia': 12},
      ],
    });
    final pase = existentes.single;
    expect(pase.id, 8);
    expect(pase.especialidad, 'Neurología');
    expect(pase.vencimiento, DateTime(2026, 12, 31));
    expect(pase.tipo, TipoPase.derivacion);
    expect(pase.estadoLegible, 'En uso');
    expect(despues.single.especialidadId, 4);
  });

  test('agregar propaga el error del backend', () async {
    final api = _api(
      (request) async => http.Response(
        jsonEncode({'detail': 'La especialidad Medicina no requiere pase.'}),
        400,
        headers: _json,
      ),
    );

    await expectLater(
      PaseRepositoryHttp(api).agregar(42, const []),
      throwsA(
        isA<ErrorDatosInvalidos>().having(
          (e) => e.mensajeDeBackend,
          'mensaje',
          'La especialidad Medicina no requiere pase.',
        ),
      ),
    );
  });

  test('un pase con tipo desconocido es inválido', () async {
    final api = _api(
      (request) async => http.Response(
        jsonEncode([_paseJson(tipo: 'OTRO')]),
        200,
        headers: _json,
      ),
    );

    await expectLater(
      PaseRepositoryHttp(api).listarDeConsulta(42),
      throwsFormatException,
    );
  });

  group('ConsultasRealizadasRepositoryHttp', () {
    test('manda el filtro y la página, y decodifica la página', () async {
      late http.Request solicitud;
      final api = _api((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({
            'contenido': [
              {
                'consultaId': 5,
                'reservaId': 73,
                'fecha': '2026-11-02',
                'hora': '09:30:00',
                'pacienteId': 42,
                'nombrePaciente': 'Ana Pérez',
                'cedulaPaciente': '12345678',
                'especialidadId': 3,
                'especialidad': 'Cardiología',
                'urlFotoPaciente': null,
                'motivoConsulta': 'Dolor',
                'diagnostico': 'Angina',
                'tratamientoIndicado': 'Reposo',
                'instruccionesSeguimiento': 'Control',
                'otrosDatos': '  ',
                'cantidadPases': 2,
              },
            ],
            'pagina': 1,
            'tamano': 20,
            'totalElementos': 21,
          }),
          200,
          headers: _json,
        );
      });

      final pagina = await ConsultasRealizadasRepositoryHttp(api)
          .listar(paciente: ' ana ', fecha: DateTime(2026, 11, 2), pagina: 1);

      expect(solicitud.url.path, '/api/consultas/realizadas');
      expect(solicitud.url.queryParameters, {
        'paciente': 'ana',
        'fecha': '2026-11-02',
        'orden': 'fecha,desc',
        'pagina': '1',
        'tamano': '20',
      });
      expect(pagina.total, 21);
      final consulta = pagina.consultas.single;
      expect(consulta.consultaId, 5);
      expect(consulta.hora, '09:30');
      expect(consulta.fecha, DateTime(2026, 11, 2));
      expect(consulta.diagnostico, 'Angina');
      expect(consulta.otrosDatos, isNull);
      expect(consulta.cantidadPases, 2);
      expect(consulta.conCantidadPases(3).cantidadPases, 3);
    });

    test('sin filtros no manda paciente ni fecha', () async {
      late http.Request solicitud;
      final api = _api((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({'contenido': [], 'totalElementos': 0}),
          200,
          headers: _json,
        );
      });

      final pagina = await ConsultasRealizadasRepositoryHttp(api).listar();

      expect(solicitud.url.queryParameters, {
        'orden': 'fecha,desc',
        'pagina': '0',
        'tamano': '20',
      });
      expect(pagina.consultas, isEmpty);
    });

    test('manda el orden elegido', () async {
      late http.Request solicitud;
      final api = _api((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({'contenido': [], 'totalElementos': 0}),
          200,
          headers: _json,
        );
      });

      await ConsultasRealizadasRepositoryHttp(api).listar(
        orden: OrdenConsultasRealizadas.paciente,
        ascendente: true,
      );

      expect(solicitud.url.queryParameters['orden'], 'paciente,asc');
    });

    test('una respuesta sin contenido es inválida', () async {
      final api = _api(
        (request) async => http.Response('{}', 200, headers: _json),
      );

      await expectLater(
        ConsultasRealizadasRepositoryHttp(api).listar(),
        throwsFormatException,
      );
    });
  });

  test('TipoPase: la especialidad de la consulta es renovación', () {
    expect(
      TipoPase.para(especialidadPase: 3, especialidadConsulta: 3),
      TipoPase.renovacion,
    );
    expect(
      TipoPase.para(especialidadPase: 4, especialidadConsulta: 3),
      TipoPase.derivacion,
    );
    expect(
      TipoPase.para(especialidadPase: 4, especialidadConsulta: null),
      TipoPase.derivacion,
    );
  });
}
