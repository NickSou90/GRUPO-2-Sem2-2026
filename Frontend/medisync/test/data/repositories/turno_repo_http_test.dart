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

http.Response detalleDe(int status, String titulo, String detalle) => respuesta(
  status,
  {'type': 'about:blank', 'title': titulo, 'detail': detalle, 'status': status},
);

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
  'estado': 'HABILITADO',
  'horasDisponibles': ['09:00:00'],
};

// Mismo TurnoDTO pero SIN `horasDisponibles` (backend previo al CU 4.1): el
// parseo debe tolerar la clave ausente.
final turnoJsonSinHoras = Map<String, Object?>.from(turnoJson)
  ..remove('horasDisponibles');

final previewJson = <String, Object?>{
  'turno': turnoJson,
  'tipo': 'TEMPORAL',
  'fechaEntradaEnVigor': '2026-10-26',
  'huellaReservasConfirmadas': 'huella-de-prueba',
  'reservasAfectadas': [
    {
      'reservaId': 301,
      'numeroEnTurno': 1,
      'nombrePaciente': 'Ana Pérez',
      'cedulaPaciente': '12345678',
      'estado': 'RESERVADO',
      'pacienteId': 90,
    },
  ],
};

void main() {
  group('TurnoRepoHttp · listarTurnos (GET /api/turnos, D-006)', () {
    test(
      'arma la query con los filtros presentes y la página pedida',
      () async {
        late Uri uri;
        final repo = TurnoRepoHttp(
          clienteCon(
            MockClient((p) async {
              uri = p.url;
              return respuesta(200, pagina([turnoJson]));
            }),
          ),
        );

        final turnos = await repo.listarTurnos(
          especialidadId: 4,
          estado: EstadoTurno.HABILITADO,
          page: 0,
          size: 10,
        );

        expect(uri.path, '/api/turnos');
        expect(uri.queryParameters['especialidadId'], '4');
        expect(uri.queryParameters['estado'], 'HABILITADO');
        expect(uri.queryParameters['page'], '0');
        expect(uri.queryParameters['size'], '10');
        expect(uri.queryParameters.containsKey('consultorioId'), isFalse);
        expect(turnos, hasLength(1));
        expect(turnos.single.id, 51);
        expect(turnos.single.estado, EstadoTurno.HABILITADO);
        expect(turnos.single.franja, '09:00 a 12:00');
      },
    );

    group('TurnoRepoHttp · listarMisTurnos (GET /api/turnos/mios)', () {
      test('envía filtros y pagina todo el listado del médico', () async {
        final solicitudes = <Uri>[];
        final repo = TurnoRepoHttp(
          clienteCon(
            MockClient((request) async {
              solicitudes.add(request.url);
              final paginaActual = int.parse(
                request.url.queryParameters['pagina']!,
              );
              final contenido = paginaActual == 0
                  ? List.generate(
                      100,
                      (indice) => {
                        ...turnoJson,
                        'id': 51 + indice,
                        'cantidadReservas': 2,
                      },
                    )
                  : [
                      {...turnoJson, 'id': 151, 'cantidadReservas': 4},
                    ];
              return respuesta(200, {
                'contenido': contenido,
                'pagina': paginaActual,
                'tamano': 100,
                'totalElementos': 101,
              });
            }),
          ),
        );

        final turnos = await repo.listarMisTurnos(
          minimoReservas: 2,
          maximoReservas: 4,
        );

        expect(solicitudes, hasLength(2));
        expect(solicitudes.first.path, '/api/turnos/mios');
        expect(solicitudes.first.queryParameters, {
          'minimoReservas': '2',
          'maximoReservas': '4',
          'pagina': '0',
          'tamano': '100',
          'orden': 'id,asc',
        });
        expect(solicitudes.last.queryParameters['pagina'], '1');
        expect(turnos, hasLength(101));
        expect(turnos.first.id, 51);
        expect(turnos.last.id, 151);
        expect(turnos.last.cantidadReservas, 4);
      });
    });

    group('TurnoRepoHttp · listarTurnosSuspendidosTemporales', () {
      test(
        'pide el listado general filtrado por estado y recorre las páginas',
        () async {
          final solicitudes = <Uri>[];
          final repo = TurnoRepoHttp(
            clienteCon(
              MockClient((request) async {
                solicitudes.add(request.url);
                final paginaActual = int.parse(
                  request.url.queryParameters['pagina']!,
                );
                final contenido = paginaActual == 0
                    ? [
                        for (var id = 1; id <= 100; id++)
                          {
                            ...turnoJson,
                            'id': id,
                            'estado': 'SUSPENDIDO_TEMPORAL',
                          },
                      ]
                    : [
                        {
                          ...turnoJson,
                          'id': 101,
                          'estado': 'SUSPENDIDO_TEMPORAL',
                        },
                      ];
                return respuesta(200, {
                  'contenido': contenido,
                  'pagina': paginaActual,
                  'tamano': 100,
                  'totalElementos': 101,
                });
              }),
            ),
          );

          final turnos = await repo.listarTurnosSuspendidosTemporales();

          // ni catálogo ni un pedido por consultorio: solo las 2 páginas
          expect(solicitudes, hasLength(2));
          expect(solicitudes.first.path, '/api/turnos/todos');
          expect(solicitudes.first.queryParameters, {
            'estado': 'SUSPENDIDO_TEMPORAL',
            'pagina': '0',
            'tamano': '100',
            'orden': 'id,asc',
          });
          expect(solicitudes[1].queryParameters['pagina'], '1');
          expect(turnos, hasLength(101));
          expect(turnos.first.id, 1);
          expect(turnos.last.id, 101);
        },
      );
    });

    group('TurnoRepoHttp · listarTodosLosTurnos', () {
      test('sin estado no manda filtros: todos los consultorios', () async {
        final solicitudes = <Uri>[];
        final repo = TurnoRepoHttp(
          clienteCon(
            MockClient((request) async {
              solicitudes.add(request.url);
              return respuesta(200, {
                'contenido': [turnoJson],
                'pagina': 0,
                'tamano': 100,
                'totalElementos': 1,
              });
            }),
          ),
        );

        final turnos = await repo.listarTodosLosTurnos();

        expect(solicitudes.single.path, '/api/turnos/todos');
        expect(solicitudes.single.queryParameters, {
          'pagina': '0',
          'tamano': '100',
          'orden': 'id,asc',
        });
        expect(turnos, hasLength(1));
      });
    });

    group('TurnoRepoHttp · listarTurnosDeConsultorio', () {
      test('envía filtros y pagina todos los turnos del consultorio', () async {
        final solicitudes = <Uri>[];
        final repo = TurnoRepoHttp(
          clienteCon(
            MockClient((request) async {
              solicitudes.add(request.url);
              final paginaActual = int.parse(
                request.url.queryParameters['pagina']!,
              );
              final contenido = paginaActual == 0
                  ? List.generate(
                      100,
                      (indice) => {...turnoJson, 'id': indice + 1},
                    )
                  : [
                      {
                        ...turnoJson,
                        'id': 101,
                        'diaSemana': 'MARTES',
                        'estado': 'SUSPENDIDO_TEMPORAL',
                      },
                    ];
              return respuesta(200, {
                'contenido': contenido,
                'pagina': paginaActual,
                'tamano': 100,
                'totalElementos': 101,
              });
            }),
          ),
        );

        final turnos = await repo.listarTurnosDeConsultorio(2);

        expect(solicitudes, hasLength(2));
        expect(solicitudes.first.path, '/api/turnos');
        expect(solicitudes.first.queryParameters, {
          'consultorioId': '2',
          'pagina': '0',
          'tamano': '100',
          'orden': 'id,asc',
        });
        expect(solicitudes.last.queryParameters['pagina'], '1');
        expect(turnos, hasLength(101));
        expect(turnos.last.diaSemana, DiaSemana.MARTES);
        expect(turnos.last.estado, EstadoTurno.SUSPENDIDO_TEMPORAL);
      });

      test('rechaza un identificador de consultorio inválido', () async {
        final repo = TurnoRepoHttp(
          clienteCon(MockClient((_) async => respuesta(200, pagina([])))),
        );

        await expectLater(
          repo.listarTurnosDeConsultorio(0),
          throwsArgumentError,
        );
      });
    });

    test('sin filtros ni paginación la query queda vacía', () async {
      late Uri uri;
      final repo = TurnoRepoHttp(
        clienteCon(
          MockClient((p) async {
            uri = p.url;
            return respuesta(200, pagina([]));
          }),
        ),
      );

      final turnos = await repo.listarTurnos();

      expect(uri.queryParameters, isEmpty);
      expect(turnos, isEmpty);
    });

    test(
      'sin la clave contenido (shape en discusión con P3) devuelve lista vacía',
      () async {
        final repo = TurnoRepoHttp(
          clienteCon(
            MockClient((p) async => respuesta(200, {'error': 'shape parcial'})),
          ),
        );

        final turnos = await repo.listarTurnos(consultorioId: 2);

        expect(turnos, isEmpty);
      },
    );
  });

  group('TurnoRepoHttp · crearTurno (POST /api/turnos, AltaTurnoRequest)', () {
    test(
      'envía el body exacto del record y mapea el TurnoDTO del 201',
      () async {
        late http.Request capturada;
        final repo = TurnoRepoHttp(
          clienteCon(
            MockClient((p) async {
              capturada = p;
              return respuesta(201, turnoJson);
            }),
          ),
        );

        final turno = await repo.crearTurno(
          diaSemana: DiaSemana.LUNES,
          horaInicio: '09:00:00',
          horaFin: '12:00:00',
          medicoId: 17,
          especialidadId: 4,
          consultorioId: 2,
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
          },
          reason:
              'AltaTurnoRequest no trae ni id ni estado ni capacidadMaxima '
              '(D-1: el cupo lo calcula el server).',
        );
        expect(
          (jsonDecode(capturada.body) as Map<String, Object?>),
          isNot(contains('capacidadMaxima')),
          reason: 'D-1: el cliente no persiste el cupo en el alta.',
        );
        expect(turno.id, 51);
        expect(turno.estado, EstadoTurno.HABILITADO);
      },
    );

    test('el 201 con horasDisponibles las parsea; sin la clave tolera y deja vacía', () async {
      final repoConHoras = TurnoRepoHttp(
        clienteCon(MockClient((p) async => respuesta(201, turnoJson))),
      );
      final repoSinHoras = TurnoRepoHttp(
        clienteCon(MockClient((p) async => respuesta(201, turnoJsonSinHoras))),
      );

      final conHoras = await repoConHoras.crearTurno(
        diaSemana: DiaSemana.LUNES,
        horaInicio: '09:00:00',
        horaFin: '12:00:00',
        medicoId: 17,
        especialidadId: 4,
        consultorioId: 2,
      );
      final sinHoras = await repoSinHoras.crearTurno(
        diaSemana: DiaSemana.LUNES,
        horaInicio: '09:00:00',
        horaFin: '12:00:00',
        medicoId: 17,
        especialidadId: 4,
        consultorioId: 2,
      );

      expect(conHoras.horasDisponibles, ['09:00:00']);
      expect(conHoras.horasDisponiblesCortas, ['09:00']);
      expect(
        sinHoras.horasDisponibles,
        isEmpty,
        reason:
            'respuesta del backend sin horasDisponibles no debe romper '
            'el parseo (tolerante)',
      );
      expect(sinHoras.horasDisponiblesCortas, isEmpty);
    });
  });

  group('TurnoRepoHttp · previsualizarSuspension (body JSON ESCALAR)', () {
    test('manda el string crudo "TEMPORAL" y decodifica el preview', () async {
      late http.Request capturada;
      final repo = TurnoRepoHttp(
        clienteCon(
          MockClient((p) async {
            capturada = p;
            return respuesta(200, previewJson);
          }),
        ),
      );

      final preview = await repo.previsualizarSuspension(
        turnoId: 51,
        tipo: TipoSuspension.TEMPORAL,
      );

      expect(
        capturada.url.toString(),
        '$urlBase/api/turnos/51/suspension/previsualizar',
      );
      // Body JSON ESCALAR: string crudo, no un objeto.
      expect(capturada.body, '"TEMPORAL"');
      expect(preview.turno.id, 51);
      expect(preview.tipo, TipoSuspension.TEMPORAL);
      expect(preview.huellaReservasConfirmadas, 'huella-de-prueba');
      expect(preview.reservasAfectadas.single.nombrePaciente, 'Ana Pérez');
    });
  });

  group('TurnoRepoHttp · confirmarSuspension (SuspenderTurnoRequest)', () {
    test(
      'envía turnoId, tipo, fecha confirmada y huella del preview',
      () async {
        late http.Request capturada;
        final repo = TurnoRepoHttp(
          clienteCon(
            MockClient((p) async {
              capturada = p;
              return respuesta(200, {
                ...turnoJson,
                'estado': 'SUSPENDIDO_TEMPORAL',
              });
            }),
          ),
        );

        final turno = await repo.confirmarSuspension(
          turnoId: 51,
          tipo: TipoSuspension.TEMPORAL,
          fechaEnVigorConfirmada: '2026-10-26',
          huellaReservasConfirmadas: 'huella-de-prueba',
        );

        expect(
          capturada.url.toString(),
          '$urlBase/api/turnos/51/suspension/confirmar',
        );
        expect(
          jsonDecode(capturada.body),
          {
            'turnoId': 51,
            'tipo': 'TEMPORAL',
            'fechaEnVigorConfirmada': '2026-10-26',
            'huellaReservasConfirmadas': 'huella-de-prueba',
          },
          reason:
              'SuspenderTurnoRequest: la huella del preview es obligatoria '
              '(400 si no coincide con las reservas al confirmar).',
        );
        expect(turno.estado, EstadoTurno.SUSPENDIDO_TEMPORAL);
      },
    );
  });

  group('TurnoRepoHttp · habilitarTurno (ModificacionTurnoRequest)', () {
    test(
      'envía día y franja corregidos y devuelve el turno HABILITADO',
      () async {
        late http.Request capturada;
        final repo = TurnoRepoHttp(
          clienteCon(
            MockClient((p) async {
              capturada = p;
              return respuesta(200, turnoJson);
            }),
          ),
        );

        final turno = await repo.habilitarTurno(
          turnoId: 51,
          diaSemana: DiaSemana.VIERNES,
          horaInicio: '08:00:00',
          horaFin: '11:00:00',
        );

        expect(capturada.url.toString(), '$urlBase/api/turnos/51/habilitacion');
        expect(jsonDecode(capturada.body), {
          'diaSemana': 'VIERNES',
          'horaInicio': '08:00:00',
          'horaFin': '11:00:00',
        });
        expect(turno.estado, EstadoTurno.HABILITADO);
      },
    );
  });

  group('TurnoRepoHttp · obtenerDatosFormularioAlta (ruta publicada por P3)', () {
    test(
      'una sola llamada a /api/turnos/formulario-alta arma los tres catálogos',
      () async {
        final paths = <String>[];
        final repo = TurnoRepoHttp(
          clienteCon(
            MockClient((p) async {
              paths.add(p.url.path);
              return respuesta(200, {
                'especialidades': [
                  {'id': 4, 'nombre': 'Terapia', 'requierePase': false},
                ],
                'consultorios': [
                  {'id': 2, 'numero': 3, 'piso': 1, 'ubicacion': 'Planta baja'},
                ],
                'medicos': [
                  {
                    'id': 17,
                    'nombre': 'Ana',
                    'apellido': 'Pérez',
                    'especialidadId': 4,
                  },
                ],
              });
            }),
          ),
        );

        final datos = await repo.obtenerDatosFormularioAlta();

        expect(paths, ['/api/turnos/formulario-alta']);
        expect(datos.especialidades.single.texto, 'Terapia');
        expect(datos.consultorios.single.texto, 'Consultorio 3');
        expect(datos.consultorios.single.ubicacion, 'Planta baja');
        expect(datos.medicos.single.texto, 'Ana Pérez');
        expect(datos.medicos.single.especialidadId, 4);
      },
    );

    test('consultorio sin ubicación presenta «Consultorio N»', () async {
      final repo = TurnoRepoHttp(
        clienteCon(
          MockClient((p) async {
            return respuesta(200, {
              'especialidades': <Map<String, Object?>>[],
              'consultorios': [
                {'id': 5, 'numero': 7, 'piso': 2},
              ],
              'medicos': <Map<String, Object?>>[],
            });
          }),
        ),
      );

      final datos = await repo.obtenerDatosFormularioAlta();

      expect(datos.consultorios.single.texto, 'Consultorio 7');
      expect(datos.medicos, isEmpty);
    });
  });

  group('TurnoRepoHttp · errores tipados propagados tal cual (RNF-09)', () {
    test('400 → ErrorDatosInvalidos con el detail del ProblemDetail', () async {
      final repo = TurnoRepoHttp(
        clienteCon(
          MockClient(
            (p) async => detalleDe(
              400,
              'Datos de turno inválidos',
              'La hora de fin debe ser posterior a la de inicio.',
            ),
          ),
        ),
      );

      final error = await falloEsperado(
        () => repo.crearTurno(
          diaSemana: DiaSemana.LUNES,
          horaInicio: '12:00:00',
          horaFin: '09:00:00',
          medicoId: 17,
          especialidadId: 4,
          consultorioId: 2,
        ),
        ErrorDatosInvalidos,
      );
      expect(
        error.mensajeDeBackend,
        'La hora de fin debe ser posterior a la de inicio.',
      );
    });

    test(
      '409 → ErrorConflicto con el detalle del solapamiento (RN-03)',
      () async {
        final repo = TurnoRepoHttp(
          clienteCon(
            MockClient(
              (p) async => detalleDe(
                409,
                'Solapamiento de turno',
                'El consultorio 2 ya tiene un turno el Lunes de 09:00 a 12:00.',
              ),
            ),
          ),
        );

        final error = await falloEsperado(
          () => repo.crearTurno(
            diaSemana: DiaSemana.LUNES,
            horaInicio: '09:00:00',
            horaFin: '12:00:00',
            medicoId: 17,
            especialidadId: 4,
            consultorioId: 2,
          ),
          ErrorConflicto,
        );
        expect(
          error.mensajeDeBackend,
          'El consultorio 2 ya tiene un turno el Lunes de 09:00 a 12:00.',
        );
        expect(error.status, 409);
      },
    );

    test('404 → ErrorNoEncontrado (TurnoInexistenteException)', () async {
      final repo = TurnoRepoHttp(
        clienteCon(
          MockClient(
            (p) async =>
                detalleDe(404, 'Turno inexistente', 'No existe el turno 999.'),
          ),
        ),
      );

      final error = await falloEsperado(
        () => repo.previsualizarSuspension(
          turnoId: 999,
          tipo: TipoSuspension.TEMPORAL,
        ),
        ErrorNoEncontrado,
      );
      expect(error.mensajeDeBackend, 'No existe el turno 999.');
    });
  });
}
