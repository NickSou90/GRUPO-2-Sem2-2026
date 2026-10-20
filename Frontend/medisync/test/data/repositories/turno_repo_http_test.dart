import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/turno_repo_http.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/turno.dart';

const urlBase = 'http://backend.local';

ApiClient clienteCon(http.Client clienteHttp) => ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: urlBase,
      cliente: clienteHttp,
    );

Map<String, Object?> pagina(List<Map<String, Object?>> contenido) => {
      'contenido': contenido,
      'pagina': 0,
      'tamano': 100,
      'totalElementos': contenido.length,
    };

http.Response respuesta(int status, Object cuerpo) => http.Response(
      jsonEncode(cuerpo),
      status,
      headers: {'content-type': 'application/json'},
    );

http.Response detalleDe(int status, String titulo, String detalle) =>
    respuesta(status, {
      'type': 'about:blank',
      'title': titulo,
      'detail': detalle,
      'status': status,
    });

Future<ApiError> falloEsperado(
  Future<Object?> Function() accion,
  Type tipo,
) async {
  try {
    await accion();
    fail('Esperaba $tipo y la llamada terminó sin error.');
  } on ApiError catch (error) {
    expect(error.runtimeType, tipo);
    return error;
  }
}

final turnoJson = <String, Object?>{
  'id': 51,
  'diaSemana': 'LUNES',
  'horaInicio': '09:00:00',
  'horaFin': '12:00:00',
  'medicoId': 17,
  'especialidadId': 4,
  'consultorioId': 2,
  'capacidadMaxima': 12,
  'estado': 'DISPONIBLE',
};

final previewJson = <String, Object?>{
  'turno': turnoJson,
  'tipo': 'TEMPORAL',
  'fechaEntradaEnVigor': '2026-10-26',
  'reservasAfectadas': [
    {
      'reservaId': 301,
      'numeroEnTurno': 1,
      'nombrePaciente': 'Ana Pérez',
      'cedulaPaciente': '12345678',
      'estado': 'RESERVADA',
      'pacienteId': 90,
    },
  ],
};

void main() {
  group('TurnoRepoHttp · listarTurnos (GET /api/turnos, D-006)', () {
    test('arma la query con los filtros presentes y la página pedida', () async {
      late Uri uri;
      final repo = TurnoRepoHttp(clienteCon(MockClient((p) async {
        uri = p.url;
        return respuesta(200, pagina([turnoJson]));
      })));

      final turnos = await repo.listarTurnos(
        especialidadId: 4,
        estado: EstadoTurno.DISPONIBLE,
        page: 0,
        size: 10,
      );

      expect(uri.path, '/api/turnos');
      expect(uri.queryParameters['especialidadId'], '4');
      expect(uri.queryParameters['estado'], 'DISPONIBLE');
      expect(uri.queryParameters['page'], '0');
      expect(uri.queryParameters['size'], '10');
      expect(uri.queryParameters.containsKey('consultorioId'), isFalse);
      expect(turnos, hasLength(1));
      expect(turnos.single.id, 51);
      expect(turnos.single.estado, EstadoTurno.DISPONIBLE);
      expect(turnos.single.franja, '09:00 a 12:00');
    });

    test('sin filtros ni paginación la query queda vacía', () async {
      late Uri uri;
      final repo = TurnoRepoHttp(clienteCon(MockClient((p) async {
        uri = p.url;
        return respuesta(200, pagina([]));
      })));

      final turnos = await repo.listarTurnos();

      expect(uri.queryParameters, isEmpty);
      expect(turnos, isEmpty);
    });

    test('sin la clave contenido (shape en discusión con P3) devuelve lista vacía',
        () async {
      final repo = TurnoRepoHttp(clienteCon(
        MockClient((p) async => respuesta(200, {'error': 'shape parcial'})),
      ));

      final turnos = await repo.listarTurnos(consultorioId: 2);

      expect(turnos, isEmpty);
    });
  });

  group('TurnoRepoHttp · crearTurno (POST /api/turnos, AltaTurnoRequest)', () {
    test('envía el body exacto del record y mapea el TurnoDTO del 201', () async {
      late http.Request capturada;
      final repo = TurnoRepoHttp(clienteCon(MockClient((p) async {
        capturada = p;
        return respuesta(201, turnoJson);
      })));

      final turno = await repo.crearTurno(
        diaSemana: DiaSemana.LUNES,
        horaInicio: '09:00:00',
        horaFin: '12:00:00',
        medicoId: 17,
        especialidadId: 4,
        consultorioId: 2,
        capacidadMaxima: 12,
      );

      expect(capturada.method, 'POST');
      expect(capturada.url.toString(), '$urlBase/api/turnos');
      expect(
        jsonDecode(capturada.body),
        {
          'diaSemana': 'LUNES',
          'horaInicio': '09:00:00',
          'horaFin': '12:00:00',
          'medicoId': 17,
          'especialidadId': 4,
          'consultorioId': 2,
          'capacidadMaxima': 12,
        },
        reason: 'AltaTurnoRequest no trae ni id ni estado.',
      );
      expect(turno.id, 51);
      expect(turno.estado, EstadoTurno.DISPONIBLE);
    });
  });

  group('TurnoRepoHttp · previsualizarSuspension (body JSON ESCALAR)', () {
    test('manda el string crudo "TEMPORAL" y decodifica el preview', () async {
      late http.Request capturada;
      final repo = TurnoRepoHttp(clienteCon(MockClient((p) async {
        capturada = p;
        return respuesta(200, previewJson);
      })));

      final preview = await repo.previsualizarSuspension(
        turnoId: 51,
        tipo: TipoSuspension.TEMPORAL,
      );

      expect(capturada.url.toString(),
          '$urlBase/api/turnos/51/suspension/previsualizar');
      // Body JSON ESCALAR: string crudo, no un objeto.
      expect(capturada.body, '"TEMPORAL"');
      expect(preview.turno.id, 51);
      expect(preview.tipo, TipoSuspension.TEMPORAL);
      expect(preview.reservasAfectadas.single.nombrePaciente, 'Ana Pérez');
    });
  });

  group('TurnoRepoHttp · confirmarSuspension (SuspenderTurnoRequest)', () {
    test('envía turnoId, tipo y la fecha confirmada del preview', () async {
      late http.Request capturada;
      final repo = TurnoRepoHttp(clienteCon(MockClient((p) async {
        capturada = p;
        return respuesta(200, {...turnoJson, 'estado': 'SUSPENDIDO_TEMPORAL'});
      })));

      final turno = await repo.confirmarSuspension(
        turnoId: 51,
        tipo: TipoSuspension.TEMPORAL,
        fechaEnVigorConfirmada: '2026-10-26',
      );

      expect(capturada.url.toString(),
          '$urlBase/api/turnos/51/suspension/confirmar');
      expect(
        jsonDecode(capturada.body),
        {
          'turnoId': 51,
          'tipo': 'TEMPORAL',
          'fechaEnVigorConfirmada': '2026-10-26',
        },
      );
      expect(turno.estado, EstadoTurno.SUSPENDIDO_TEMPORAL);
    });
  });

  group('TurnoRepoHttp · habilitarTurno (ModificacionTurnoRequest)', () {
    test('envía día y franja corregidos y devuelve el turno DISPONIBLE', () async {
      late http.Request capturada;
      final repo = TurnoRepoHttp(clienteCon(MockClient((p) async {
        capturada = p;
        return respuesta(200, turnoJson);
      })));

      final turno = await repo.habilitarTurno(
        turnoId: 51,
        diaSemana: DiaSemana.VIERNES,
        horaInicio: '08:00:00',
        horaFin: '11:00:00',
      );

      expect(capturada.url.toString(), '$urlBase/api/turnos/51/habilitacion');
      expect(
        jsonDecode(capturada.body),
        {'diaSemana': 'VIERNES', 'horaInicio': '08:00:00', 'horaFin': '11:00:00'},
      );
      expect(turno.estado, EstadoTurno.DISPONIBLE);
    });
  });

  group('TurnoRepoHttp · obtenerDatosFormularioAlta (plan B)', () {
    test('combina especialidades, consultorios y usuarios (perfil MEDICO)',
        () async {
      final paths = <String>[];
      final repo = TurnoRepoHttp(clienteCon(MockClient((p) async {
        paths.add(p.url.path);
        final contenido = switch (p.url.path) {
          '/api/especialidades' => [
              {'id': 4, 'nombre': 'Terapia', 'requierePase': false},
            ],
          '/api/consultorios' => [
              {'id': 2, 'numero': 3, 'piso': 1, 'ubicacion': 'Planta baja'},
            ],
          '/api/usuarios' => [
              {
                'id': 17,
                'nombre': 'Ana',
                'apellido': 'Pérez',
                'perfil': 'MEDICO',
                'especialidadId': 4,
              },
              {
                'id': 90,
                'nombre': 'Beto',
                'apellido': 'Sosa',
                'perfil': 'PACIENTE',
              },
            ],
          _ => <Map<String, Object?>>[],
        };
        return respuesta(200, pagina(contenido));
      })));

      final datos = await repo.obtenerDatosFormularioAlta();

      expect(paths, unorderedEquals(['/api/especialidades', '/api/consultorios', '/api/usuarios']));
      expect(datos.especialidades.single.texto, 'Terapia');
      expect(datos.consultorios.single.texto, 'Planta baja');
      // Solo médicos: el perfil PACIENTE queda fuera.
      expect(datos.medicos.single.texto, 'Ana Pérez');
      expect(datos.medicos.single.especialidadId, 4);
    });

    test('consultorio sin ubicación presenta «Consultorio N»', () async {
      final repo = TurnoRepoHttp(clienteCon(MockClient((p) async {
        final contenido = switch (p.url.path) {
          '/api/consultorios' => [
              {'id': 5, 'numero': 7, 'piso': 2},
            ],
          _ => <Map<String, Object?>>[],
        };
        return respuesta(200, pagina(contenido));
      })));

      final datos = await repo.obtenerDatosFormularioAlta();

      expect(datos.consultorios.single.texto, 'Consultorio 7');
      expect(datos.medicos, isEmpty);
    });
  });

  group('TurnoRepoHttp · errores tipados propagados tal cual (RNF-09)', () {
    test('400 → ErrorDatosInvalidos con el detail del ProblemDetail', () async {
      final repo = TurnoRepoHttp(clienteCon(
        MockClient(
          (p) async => detalleDe(
            400,
            'Datos de turno inválidos',
            'La hora de fin debe ser posterior a la de inicio.',
          ),
        ),
      ));

      final error = await falloEsperado(
        () => repo.crearTurno(
          diaSemana: DiaSemana.LUNES,
          horaInicio: '12:00:00',
          horaFin: '09:00:00',
          medicoId: 17,
          especialidadId: 4,
          consultorioId: 2,
          capacidadMaxima: 12,
        ),
        ErrorDatosInvalidos,
      );
      expect(error.mensajeDeBackend, 'La hora de fin debe ser posterior a la de inicio.');
    });

    test('409 → ErrorConflicto con el detalle del solapamiento (RN-03)', () async {
      final repo = TurnoRepoHttp(clienteCon(
        MockClient(
          (p) async => detalleDe(
            409,
            'Solapamiento de turno',
            'El consultorio 2 ya tiene un turno el Lunes de 09:00 a 12:00.',
          ),
        ),
      ));

      final error = await falloEsperado(
        () => repo.crearTurno(
          diaSemana: DiaSemana.LUNES,
          horaInicio: '09:00:00',
          horaFin: '12:00:00',
          medicoId: 17,
          especialidadId: 4,
          consultorioId: 2,
          capacidadMaxima: 12,
        ),
        ErrorConflicto,
      );
      expect(
        error.mensajeDeBackend,
        'El consultorio 2 ya tiene un turno el Lunes de 09:00 a 12:00.',
      );
      expect(error.status, 409);
    });

    test('404 → ErrorNoEncontrado (TurnoInexistenteException)', () async {
      final repo = TurnoRepoHttp(clienteCon(
        MockClient(
          (p) async => detalleDe(404, 'Turno inexistente', 'No existe el turno 999.'),
        ),
      ));

      final error = await falloEsperado(
        () => repo.previsualizarSuspension(turnoId: 999, tipo: TipoSuspension.TEMPORAL),
        ErrorNoEncontrado,
      );
      expect(error.mensajeDeBackend, 'No existe el turno 999.');
    });
  });
}
