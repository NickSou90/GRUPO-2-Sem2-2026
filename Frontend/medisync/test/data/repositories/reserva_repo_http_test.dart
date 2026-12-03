// Tests del `ReservaRepoHttp` (CU 2.2 fase lógica — plan §M3.2) con el
// `MockClient` de `http.testing` (patrón F5: `turno_repo_http_test.dart`).
//
// Cobertura mínima del plan: queries EXACTOS de catálogos (`page/size/sort`)
// y de turnos (`consultorioId & pagina & tamano & orden`), decodificación de
// `contenido`, juntura consultorios → turnos con filtro `HABILITADO`,
// paginación cuando `totalElementos > 100`, `horariosDeTurno` (llamadas con
// `?fecha=` por cada fecha del horizonte, horas de `horasDisponibles` →
// 'HH:mm', horas ya pasadas de hoy excluidas, fecha sin turno/sin horas →
// fecha ausente, `numero` = índice+1 SOLO presentacional), `confirmarReserva`
// (body EXACTO {turnoId, fecha 'yyyy-MM-dd', hora 'HH:mm:ss'}; parse del 201
// con el `ReservaDTO` completo; tabla 400/401/404/409/500/timeout → ApiError
// correcto con `mensajeDeBackend` del `ProblemDetail`), `datosDelPaciente()`
// → null SIN tocar HTTP y `obtenerReservasPaciente` (RF-10: GET /api/reservas
// SIN `pacienteId`, paginado español, multi-página, decodificación del
// `ReservaDetalleDTO` anidado con composición fecha+hora y propagación de
// 401/403).
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/reserva_repo_http.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/domain/models/turno.dart';

const urlBase = 'http://backend.local';

/// Reloj fijo: lunes 26/10/2026 08:00 (mismo instante que el resto de la
/// suite del CU 2.2 — todas las expectations de fechas son deterministas).
final ahoraFija = DateTime(2026, 10, 26, 8, 0);

ApiClient apiCon(http.Client clienteHttp) => ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: urlBase,
      cliente: clienteHttp,
    );

/// El reloj inyectable solo importa en `horariosDeTurno`; igual se pasa
/// fijo en todos los tests para dejarlos deterministas.
ReservaRepoHttp repoCon(
  http.Client clienteHttp, {
  DateTime Function()? ahora,
}) =>
    ReservaRepoHttp(apiCon(clienteHttp), ahora: ahora);

Map<String, Object?> pagina(
  List<Map<String, Object?>> contenido, {
  int total = -1,
}) =>
    {
      'contenido': contenido,
      'pagina': 0,
      'tamano': 100,
      'totalElementos': total < 0 ? contenido.length : total,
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

// ---------------------------------------------------------------------------
// Fixtures (shapes de F1: EspecialidadDTO / ConsultorioDTO / TurnoDTO con
// `horasDisponibles` de D-3 / ReservaDTO)
// ---------------------------------------------------------------------------

Map<String, Object?> especialidadJson(int id, {required bool requierePase}) =>
    {'id': id, 'nombre': 'Especialidad $id', 'requierePase': requierePase};

Map<String, Object?> consultorioJson(int id, {String? ubicacion}) =>
    {'id': id, 'numero': id, 'piso': 1, 'ubicacion': ubicacion};

Map<String, Object?> turnoJson(
  int id, {
  String dia = 'MIERCOLES',
  int consultorioId = 3,
  List<String> horasDisponibles = const ['09:00:00', '10:30:00'],
  String estado = 'HABILITADO',
}) =>
    {
      'id': id,
      'diaSemana': dia,
      'horaInicio': '09:00:00',
      'horaFin': '12:00:00',
      'medicoId': 17,
      'especialidadId': 4,
      'consultorioId': consultorioId,
      'capacidadMaxima': 12,
      'estado': estado,
      'horasDisponibles': horasDisponibles,
    };

/// El turno que la UI compone para la agenda del CU (ids de TurnoDTO, sin
/// nombres) — se inyecta en `horariosDeTurno` tal como llegará de la M4.
TurnoReservable turnoDeAgenda({String? dia, int? consultorioId}) =>
    TurnoReservable(
      id: 11,
      medicoId: 17,
      especialidadId: 4,
      consultorioId: consultorioId ?? 3,
      diaSemana: DiaSemana.desdeJson(dia ?? 'MIERCOLES'),
      horaInicio: '09:00:00',
      horaFin: '12:00:00',
      estado: EstadoTurno.HABILITADO,
      capacidadMaxima: 12,
    );

final reservaJson = <String, Object?>{
  // ReservaDTO completo del 201, con los del ticket (§5 del plan).
  'id': 74930,
  'pacienteId': 1,
  'medicoId': 17,
  'especialidadId': 4,
  'turnoId': 11,
  'fecha': '2026-11-11',
  'numeroEnTurno': 3,
  'estado': 'RESERVADO',
};

/// `ReservaDetalleDTO` de `GET /api/reservas` (RF-10, plan §4.1): shape
/// DISTINTO del `ReservaDTO` del POST — fecha/hora SEPARADAS y los objetos
/// anidados `medico`/`especialidad`/`consultorio`/`pase`.
Map<String, Object?> reservaDetalleJson(
  int id, {
  int turnoId = 11,
  int numeroEnTurno = 3,
  String estado = 'RESERVADO',
  String fecha = '2026-11-11',
  String hora = '10:30:00',
  int medicoId = 17,
  int especialidadId = 4,
  int consultorioId = 3,
}) =>
    {
      'id': id,
      'estado': estado,
      'fecha': fecha,
      'hora': hora,
      'numeroEnTurno': numeroEnTurno,
      'turnoId': turnoId,
      'medico': {
        'id': medicoId,
        'nombre': 'Médico $medicoId',
        'apellido': 'Apellido $medicoId',
      },
      'especialidad': {
        'id': especialidadId,
        'nombre': 'Especialidad $especialidadId',
        'descripcion': 'Descripción $especialidadId',
        'requierePase': false,
      },
      'consultorio': {
        'id': consultorioId,
        'numero': consultorioId,
        'piso': 1,
        'ubicacion': 'PB',
      },
      'pase': {'id': 900, 'fechaVencimiento': '2026-12-31'},
    };

void main() {
  group('ReservaRepoHttp · cargarCatalogo (Spring Pageable, §7.1)', () {
    test('consulta /api/especialidades y /api/consultorios con page/size/sort',
        () async {
      final uris = <Uri>[];
      final repo = repoCon(
        MockClient((p) async {
          uris.add(p.url);
          if (p.url.path == '/api/especialidades') {
            return respuesta(
                200, pagina([especialidadJson(4, requierePase: true)]));
          }
          return respuesta(200, pagina([consultorioJson(2, ubicacion: 'PB')]));
        }),
        ahora: () => ahoraFija,
      );

      final catalogo = await repo.cargarCatalogo();

      expect(
          uris.map((u) => u.path), ['/api/especialidades', '/api/consultorios']);
      for (final uri in uris) {
        // Query EXACTA de los catálogos (divergencia congelada: NO
        // pagina/tamano/orden acá).
        expect(uri.queryParameters['page'], '0');
        expect(uri.queryParameters['size'], '100');
        expect(uri.queryParameters['sort'], 'id');
      }
      expect(catalogo.especialidades.single.id, 4);
      expect(catalogo.especialidades.single.requierePase, isTrue);
      expect(catalogo.consultorios.single.nombre, 'Consultorio 2');
    });

    test('decodifica `contenido` y aplica la dedup defensiva por id SIN romper '
        'el orden estable', () async {
      final repo = repoCon(
        MockClient((p) async {
          if (p.url.path == '/api/especialidades') {
            return respuesta(200, pagina([
              {'id': 2, 'nombre': 'A', 'requierePase': false},
              {'id': 1, 'nombre': 'B', 'requierePase': false},
              // Duplicados defensivos: llegadas repetidas de los dos ids.
              {'id': 2, 'nombre': 'A', 'requierePase': false},
              {'id': 1, 'nombre': 'B', 'requierePase': false},
            ]));
          }
          return respuesta(200, pagina(<Map<String, Object?>>[]));
        }),
        ahora: () => ahoraFija,
      );

      final catalogo = await repo.cargarCatalogo();

      // Primera aparición gana; el orden de afectación queda intacto.
      expect(catalogo.especialidades.map((e) => e.nombre).toList(), ['A', 'B']);
      expect(catalogo.consultorios, isEmpty);
    });

    test('consultorio sin ubicación presenta «Consultorio N»', () async {
      final repo = repoCon(
        MockClient((p) async {
          if (p.url.path == '/api/especialidades') {
            return respuesta(200, pagina(<Map<String, Object?>>[]));
          }
          // Shape SIN 'ubicacion' (mismo caso del formulario-alta CU 4.1):
          return respuesta(200, pagina([consultorioJson(7)]));
        }),
        ahora: () => ahoraFija,
      );

      final catalogo = await repo.cargarCatalogo();

      expect(catalogo.consultorios.single.nombre, 'Consultorio 7');
    });
  });

  group('ReservaRepoHttp · listarTurnosHabilitados (E1, /api/turnos/habilitados)',
      () {
    test('UN listado directo con pagina & tamano & orden, CERO requests a '
        '/api/consultorios', () async {
      final uris = <Uri>[];
      final repo = repoCon(
        MockClient((p) async {
          uris.add(p.url);
          return respuesta(200, pagina([
            turnoJson(51, dia: 'LUNES', consultorioId: 2),
          ]));
        }),
        ahora: () => ahoraFija,
      );

      final turnos = await repo.listarTurnosHabilitados();

      expect(uris, hasLength(1));
      expect(uris.single.path, '/api/turnos/habilitados');
      expect(uris.single.queryParameters,
          {'pagina': '0', 'tamano': '100', 'orden': 'id,asc'});
      expect(turnos.single.id, 51);
      expect(turnos.single.estado, EstadoTurno.HABILITADO);
      expect(turnos.single.diaSemana, DiaSemana.LUNES);
      expect(turnos.single.consultorioId, 2);
      expect(turnos.single.capacidadMaxima, 12);
      // Sin nombres inventados: el TurnoDTO viaja solo con IDs.
      expect(turnos.single.nombreEspecialidad, isNull);
      expect(turnos.single.nombreConsultorio, isNull);
    });

    test('multi-página: agota pagina=0, 1 y respeta el orden de llegada',
        () async {
      final paginasPedidas = <String>[];
      final repo = repoCon(
        MockClient((p) async {
          paginasPedidas.add(p.url.queryParameters['pagina']!);
          final numero = int.parse(p.url.queryParameters['pagina']!);
          final ids = numero == 0
              ? [for (var i = 0; i < 100; i++) i]
              : [for (var i = 100; i < 150; i++) i];
          return respuesta(200, {
            ...pagina([for (final id in ids) turnoJson(id)], total: 150),
            'pagina': numero,
          });
        }),
        ahora: () => ahoraFija,
      );

      final turnos = await repo.listarTurnosHabilitados();

      expect(paginasPedidas, ['0', '1']);
      expect(turnos.map((t) => t.id), [for (var i = 0; i < 150; i++) i]);
    });

    test('500 PROPAGA el error completo (RNF-09)', () async {
      final repo = repoCon(
        MockClient((p) async => respuesta(500, {
              'detail': 'Ocurrió un problema del servidor interno.',
            })),
        ahora: () => ahoraFija,
      );

      final error = await falloEsperado(
        () => repo.listarTurnosHabilitados(),
        ErrorServidor,
      );
      expect(error.mensajeDeBackend, 'Ocurrió un problema del servidor interno.');
    });
  });

  group('ReservaRepoHttp · agendasDeTurnos (E2, /api/turnos/agenda)', () {
    Map<String, Object?> agendaJson(
      int turnoId,
      Map<String, List<String>> dias,
    ) =>
        {
          'turnoId': turnoId,
          'dias': [
            for (final entrada in dias.entries)
              {'fecha': entrada.key, 'horasDisponibles': entrada.value},
          ],
        };

    TurnoReservable turno(int id, {int consultorioId = 3}) => TurnoReservable(
          id: id,
          medicoId: 17,
          especialidadId: 4,
          consultorioId: consultorioId,
          diaSemana: DiaSemana.MIERCOLES,
          horaInicio: '09:00:00',
          horaFin: '12:00:00',
          estado: EstadoTurno.HABILITADO,
          capacidadMaxima: 12,
        );

    test('UN solo GET con el CSV de ids y la ventana inclusiva hoy..hoy+27',
        () async {
      final uris = <Uri>[];
      final repo = repoCon(
        MockClient((p) async {
          uris.add(p.url);
          return respuesta(200, [
            agendaJson(11, {'2026-10-28': ['09:00:00']}),
            agendaJson(12, {'2026-10-28': ['10:00:00']}),
          ]);
        }),
        ahora: () => ahoraFija,
      );

      final agendas = await repo.agendasDeTurnos([turno(11), turno(12)]);

      expect(uris, hasLength(1));
      expect(uris.single.path, '/api/turnos/agenda');
      expect(uris.single.queryParameters, {
        'turnoIds': '11,12',
        'desde': '2026-10-26',
        'hasta': '2026-11-22',
      });
      expect(agendas.keys, unorderedEquals([11, 12]));
    });

    test('decodifica las shapes: «HH:mm» ordenado, numero índice+1, grupo '
        'único del consultorio del turno', () async {
      final repo = repoCon(
        MockClient((p) async => respuesta(200, [
              // Desorden a propósito: el repo ordena por hora y por fecha.
              agendaJson(11, {
                '2026-11-04': ['09:00:00'],
                '2026-10-28': ['10:30:00', '09:00:00', '11:15:00'],
              }),
            ])),
        ahora: () => ahoraFija,
      );

      final agendas = await repo.agendasDeTurnos([turno(11, consultorioId: 5)]);
      final dias = agendas[11]!;

      expect(dias.map((d) => d.fecha),
          [DateTime(2026, 10, 28), DateTime(2026, 11, 4)]);
      final grupo = dias.first.grupos.single;
      expect(grupo.consultorioId, 5);
      expect(grupo.consultorio, isNull);
      expect(grupo.horarios.map((h) => h.hora), ['09:00', '10:30', '11:15']);
      expect(grupo.horarios.map((h) => h.numero), [1, 2, 3]);
      expect(grupo.horarios.first.turnoId, 11);
      expect(dias.first.total, 3);
    });

    test('fecha sin cupo llega COMPLETA y las horas ya pasadas de hoy se '
        'ocultan (solo presentación: el server manda todas)', () async {
      final repo = repoCon(
        MockClient((p) async => respuesta(200, [
              agendaJson(11, {
                // HOY (lunes 26/10 08:00): 06:00 y 08:00 ya pasaron.
                '2026-10-26': ['06:00:00', '08:00:00', '09:30:00'],
                '2026-11-02': <String>[],
                '2026-11-09': ['09:00:00'],
              }),
            ])),
        ahora: () => ahoraFija,
      );

      final dias = (await repo.agendasDeTurnos([turno(11)]))[11]!;

      expect(dias.map((d) => d.fecha), [
        DateTime(2026, 10, 26),
        DateTime(2026, 11, 2),
        DateTime(2026, 11, 9),
      ]);
      expect(dias.map((d) => d.completo), [false, true, false]);
      expect(dias[1].grupos, isEmpty);
      expect(dias.first.grupos.single.horarios.single.hora, '09:30');
      expect(dias.first.grupos.single.horarios.single.numero, 1);
    });

    test('turno omitido por el server (suspendido/inexistente) → lista vacía, '
        'sin frenar el resto', () async {
      final repo = repoCon(
        MockClient((p) async => respuesta(200, [
              agendaJson(11, {'2026-10-28': ['09:00:00']}),
            ])),
        ahora: () => ahoraFija,
      );

      final agendas = await repo.agendasDeTurnos([turno(11), turno(99)]);

      expect(agendas[11], hasLength(1));
      expect(agendas[99], isEmpty);
    });

    test('más de 50 turnos se reparten en lotes de 50', () async {
      final lotes = <String>[];
      final repo = repoCon(
        MockClient((p) async {
          lotes.add(p.url.queryParameters['turnoIds']!);
          return respuesta(200, <Object?>[]);
        }),
        ahora: () => ahoraFija,
      );

      await repo.agendasDeTurnos([for (var id = 1; id <= 51; id++) turno(id)]);

      expect(lotes, hasLength(2));
      expect(lotes.first.split(','), hasLength(50));
      expect(lotes.last, '51');
    });

    test('lote vacío → {} sin ninguna llamada', () async {
      var llamadas = 0;
      final repo = repoCon(
        MockClient((p) async {
          llamadas++;
          return respuesta(200, <Object?>[]);
        }),
        ahora: () => ahoraFija,
      );

      expect(await repo.agendasDeTurnos(const []), isEmpty);
      expect(llamadas, 0);
    });

    test('400 PROPAGA el ApiError tal cual (RNF-09)', () async {
      final repo = repoCon(
        MockClient((p) async => detalleDe(
            400, 'Datos de turno inválidos', 'Indique al menos un turno.')),
        ahora: () => ahoraFija,
      );

      final error = await falloEsperado(
        () => repo.agendasDeTurnos([turno(11)]),
        ErrorDatosInvalidos,
      );
      expect(error.mensajeDeBackend, 'Indique al menos un turno.');
    });

    test('horariosDeTurno delega en la agenda de un solo turno', () async {
      final uris = <Uri>[];
      final repo = repoCon(
        MockClient((p) async {
          uris.add(p.url);
          return respuesta(200, [
            agendaJson(11, {'2026-10-28': ['09:00:00']}),
          ]);
        }),
        ahora: () => ahoraFija,
      );

      final dias = await repo.horariosDeTurno(turnoDeAgenda());

      expect(uris.single.path, '/api/turnos/agenda');
      expect(uris.single.queryParameters['turnoIds'], '11');
      expect(dias.single.fecha, DateTime(2026, 10, 28));
    });
  });

  group('ReservaRepoHttp · confirmarReserva (POST /api/reservas, §7.4)', () {
    test('envía el body EXACTO {turnoId, fecha yyyy-MM-dd, hora HH:mm:ss} y '
        'parsea el ReservaDTO del 201 (con opcionales)', () async {
      late http.Request capturada;
      final repo = repoCon(
        MockClient((p) async {
          capturada = p;
          return respuesta(201, reservaJson);
        }),
        ahora: () => ahoraFija,
      );

      final reserva = await repo.confirmarReserva(
        turnoId: 11,
        fecha: DateTime(2026, 11, 11),
        hora: '09:00:00',
      );

      expect(capturada.method, 'POST');
      expect(capturada.url.toString(), '$urlBase/api/reservas');
      expect(
        jsonDecode(capturada.body),
        {'turnoId': 11, 'fecha': '2026-11-11', 'hora': '09:00:00'},
        reason: 'ReservaRequest congelado con P3/P4 (D-5): la hora NO la '
            're-formatea el repo; viaja tal cual la pasó el VM.',
      );
      expect(reserva.id, 74930);
      expect(reserva.turnoId, 11);
      expect(reserva.fecha, DateTime(2026, 11, 11));
      expect(reserva.numeroEnTurno, 3);
      expect(reserva.estado, EstadoReserva.RESERVADO);
      expect(reserva.medicoId, 17);
      expect(reserva.especialidadId, 4);
      expect(reserva.pacienteId, 1);
    });
  });

  group('ReservaRepoHttp · obtenerReservasPaciente (RF-10, GET /api/reservas)',
      () {
    test('consulta /api/reservas SIN pacienteId y con paginado español '
        'pagina=0 & tamano=100', () async {
      final uris = <Uri>[];
      final repo = repoCon(
        MockClient((p) async {
          uris.add(p.url);
          return respuesta(200, pagina([reservaDetalleJson(74921)]));
        }),
        ahora: () => ahoraFija,
      );

      final reservas = await repo.obtenerReservasPaciente('1');

      expect(uris, hasLength(1));
      final uri = uris.single;
      expect(uri.path, '/api/reservas');
      // RF-10: el paciente lo resuelve la sesión (RN-08); el parámetro
      // `pacienteId` de la firma es SOLO para el modo demo/mock.
      expect(uri.queryParameters.containsKey('pacienteId'), isFalse);
      expect(uri.queryParameters.containsKey('id'), isFalse);
      expect(uri.queryParameters['pagina'], '0');
      // `tamano` máximo de la API: con más de una página se itera 0, 1, …
      expect(uri.queryParameters['tamano'], '100');
      expect(uri.queryParameters, {'pagina': '0', 'tamano': '100'});
      expect(reservas, hasLength(1));
      // Nombres del detalle: no dependen de que el turno siga habilitado.
      expect(reservas.single.nombreEspecialidad, 'Especialidad 4');
      expect(reservas.single.nombreConsultorio, 'Consultorio 3');
    });

    test('totalElementos=120 agota 2 páginas (pagina=0 y 1) y acumula el '
        'contenido hasta el total', () async {
      final paginasPedidas = <String>[];
      final repo = repoCon(
        MockClient((p) async {
          final paginaPedida = p.url.queryParameters['pagina']!;
          paginasPedidas.add(paginaPedida);
          final indice = int.parse(paginaPedida);
          final desde = indice * 100;
          final hasta = indice == 0 ? 100 : 120;
          return respuesta(
            200,
            pagina([
              for (var i = desde; i < hasta; i++)
                reservaDetalleJson(1000 + i),
            ], total: 120),
          );
        }),
        ahora: () => ahoraFija,
      );

      final reservas = await repo.obtenerReservasPaciente('1');

      expect(paginasPedidas, ['0', '1']);
      expect(reservas, hasLength(120));
      expect(reservas.first.id, 1000);
      expect(reservas.last.id, 1119);
    });

    test('decodifica el ReservaDetalleDTO anidado y compone fecha+hora: '
        '10:30:00 → DateTime(…, 10, 30)', () async {
      final repo = repoCon(
        MockClient(
          (p) async => respuesta(
            200,
            pagina([
              reservaDetalleJson(
                74921,
                turnoId: 11,
                numeroEnTurno: 3,
                estado: 'RESERVADO',
                fecha: '2026-11-11',
                hora: '10:30:00',
                medicoId: 17,
                especialidadId: 4,
              ),
            ]),
          ),
        ),
        ahora: () => ahoraFija,
      );

      final reserva = (await repo.obtenerReservasPaciente('pac-01')).single;

      // Ids/cardinales del DTO anidado (`medico{id,...}`,
      // `especialidad{id,...}`) → ids planos del `Reserva` web.
      expect(reserva.id, 74921);
      expect(reserva.turnoId, 11);
      expect(reserva.numeroEnTurno, 3);
      expect(reserva.estado, EstadoReserva.RESERVADO);
      expect(reserva.medicoId, 17);
      expect(reserva.especialidadId, 4);
      // `fecha` LocalDate + `hora` LocalTime se COMPONEN en el DateTime
      // único del dominio (`_fechaConHoraDe`).
      expect(reserva.fecha, DateTime(2026, 11, 11, 10, 30));
      expect(reserva.fecha.hour, 10);
      expect(reserva.fecha.minute, 30);
      expect(reserva.fecha.second, 0);
    });

    test('401 → ErrorSesion propagado tal cual (sin catch silencioso)',
        () async {
      final repo = repoCon(
        MockClient(
          (p) async =>
              detalleDe(401, 'No autenticado', 'Token expirado o inválido.'),
        ),
        ahora: () => ahoraFija,
      );

      final error = await falloEsperado(
        () => repo.obtenerReservasPaciente('1'),
        ErrorSesion,
      );
      expect(error.mensajeDeBackend, 'Token expirado o inválido.');
      expect(error.status, 401);
    });

    test('403 → ErrorSesion propagado tal cual (rol sin permiso)', () async {
      final repo = repoCon(
        MockClient(
          (p) async => detalleDe(
            403,
            'Acceso denegado',
            'No tiene permisos para listar reservas.',
          ),
        ),
        ahora: () => ahoraFija,
      );

      final error = await falloEsperado(
        () => repo.obtenerReservasPaciente('1'),
        ErrorSesion,
      );
      expect(error.mensajeDeBackend, 'No tiene permisos para listar reservas.');
      expect(error.status, 403);
    });

    test('lista vacía → [] sin excepción', () async {
      final repo = repoCon(
        MockClient(
            (p) async => respuesta(200, pagina(<Map<String, Object?>>[]))),
        ahora: () => ahoraFija,
      );

      expect(await repo.obtenerReservasPaciente('1'), isEmpty);
    });
  });

  // ===========================================================================
  // RF-10 con búsqueda — `historialReservasPaciente` (filtros §5.1 en query)
  // ===========================================================================
  group('ReservaRepoHttp · historialReservasPaciente (RF-10 con filtros)', () {
    test('query EXACTA: filtros §5.1 + drenaje pagina=0 & tamano=100, SIN '
        'pacienteId (RN-08)', () async {
      final uris = <Uri>[];
      final repo = repoCon(
        MockClient((p) async {
          uris.add(p.url);
          return respuesta(200, pagina([reservaDetalleJson(74921)]));
        }),
        ahora: () => ahoraFija,
      );

      final reservas = await repo.historialReservasPaciente(
        'pac-01',
        filtros: (
          especialidadId: 3,
          desde: DateTime(2026, 11, 1),
          hasta: DateTime(2026, 11, 30),
          orden: OrdenHistorial.descendente,
        ),
      );

      expect(uris, hasLength(1));
      final uri = uris.single;
      expect(uri.path, '/api/reservas');
      // Query EXACTA del milestone M1 (§6 M1 + §5.1): los filtros viajan
      // como los pide el contrato (`desde`/`hasta` parte-date ISO,
      // `orden` UPPERCASE) y el drenaje repite pagina/tamano=100.
      expect(uri.queryParameters, {
        'especialidadId': '3',
        'desde': '2026-11-01',
        'hasta': '2026-11-30',
        'orden': 'DESC',
        'pagina': '0',
        'tamano': '100',
      });
      // RN-08: el paciente lo resuelve la sesión — ese parámetro nunca
      // viaja en query (el de la firma es SOLO para el mock).
      expect(uri.queryParameters.containsKey('pacienteId'), isFalse);
      expect(reservas, hasLength(1));
      expect(reservas.single.id, 74921);
      expect(reservas.single.fecha, DateTime(2026, 11, 11, 10, 30));
    });

    test('sin filtros (null) ⇒ query JUSTO la del drenaje (igual que '
        'obtenerReservasPaciente): sin orden/especialidad/fechas', () async {
      final uris = <Uri>[];
      final repo = repoCon(
        MockClient((p) async {
          uris.add(p.url);
          return respuesta(200, pagina([reservaDetalleJson(74921)]));
        }),
        ahora: () => ahoraFija,
      );

      await repo.historialReservasPaciente('1');

      // El parámetro OMITIDO deja el default del backend («recientes
      // primero», DESC): nada de 'orden=' vacío ni campos nulos.
      expect(uris.single.queryParameters, {'pagina': '0', 'tamano': '100'});
    });

    test('filtros PARCIALES: solo lo seteado viaja (orden ASC sin fechas ni '
        'especialidad)', () async {
      final uris = <Uri>[];
      final repo = repoCon(
        MockClient((p) async {
          uris.add(p.url);
          return respuesta(200, pagina([reservaDetalleJson(74170)]));
        }),
        ahora: () => ahoraFija,
      );

      await repo.historialReservasPaciente(
        '1',
        filtros: (especialidadId: null, desde: null, hasta: null,
            orden: OrdenHistorial.ascendente),
      );

      expect(
        uris.single.queryParameters,
        {'orden': 'ASC', 'pagina': '0', 'tamano': '100'},
      );
    });

    test('drenaje multi-página: CADA página repite TODOS los filtros (el '
        'backend pagina el resultado ya filtrado)', () async {
      final pedidos = <Map<String, String>>[];
      final repo = repoCon(
        MockClient((p) async {
          pedidos.add(Map<String, String>.of(p.url.queryParameters));
          final indice = int.parse(p.url.queryParameters['pagina']!);
          final desde = indice * 100;
          final hasta = indice == 0 ? 100 : 120;
          return respuesta(
            200,
            pagina([
              for (var i = desde; i < hasta; i++) reservaDetalleJson(2000 + i),
            ], total: 120),
          );
        }),
        ahora: () => ahoraFija,
      );

      final reservas = await repo.historialReservasPaciente(
        '1',
        filtros: (
          especialidadId: 3,
          desde: DateTime(2026, 11, 1),
          hasta: DateTime(2026, 11, 30),
          orden: OrdenHistorial.ascendente,
        ),
      );

      // Dos páginas (0 y 1) y AMBAS con los filtros completos.
      expect(pedidos, hasLength(2));
      for (final pedido in pedidos) {
        expect(pedido['especialidadId'], '3',
            reason: 'cada página repite TODOS los filtros');
        expect(pedido['desde'], '2026-11-01');
        expect(pedido['hasta'], '2026-11-30');
        expect(pedido['orden'], 'ASC');
        expect(pedido['tamano'], '100');
      }
      expect(pedidos[0]['pagina'], '0');
      expect(pedidos[1]['pagina'], '1');
      expect(reservas, hasLength(120));
      expect(reservas.first.id, 2000);
      expect(reservas.last.id, 2119);
    });

    test('400 orden inválido → ErrorDatosInvalidos TAL CUAL (sin '
        'reempaquetar, RNF-09)', () async {
      final repo = repoCon(
        MockClient(
          (p) async => detalleDe(
            400,
            'Datos de reserva inválidos',
            'El orden debe ser ASC o DESC.',
          ),
        ),
        ahora: () => ahoraFija,
      );

      final error = await falloEsperado(
        () => repo.historialReservasPaciente(
          '1',
          filtros: (
            especialidadId: null,
            desde: null,
            hasta: null,
            orden: OrdenHistorial.ascendente,
          ),
        ),
        ErrorDatosInvalidos,
      );
      expect(error.mensajeDeBackend, 'El orden debe ser ASC o DESC.');
      expect(error.status, 400);
    });

    test('401 → ErrorSesion TAL CUAL (sesión expirada, banner con '
        'reintentar aguas abajo)', () async {
      final repo = repoCon(
        MockClient(
          (p) async =>
              detalleDe(401, 'No autenticado', 'Token expirado o inválido.'),
        ),
        ahora: () => ahoraFija,
      );

      final error = await falloEsperado(
        () => repo.historialReservasPaciente('1'),
        ErrorSesion,
      );
      expect(error.mensajeDeBackend, 'Token expirado o inválido.');
      expect(error.status, 401);
    });

    test('lista filtrada vacía del backend → [] sin excepción', () async {
      final repo = repoCon(
        MockClient(
            (p) async => respuesta(200, pagina(<Map<String, Object?>>[]))),
        ahora: () => ahoraFija,
      );

      expect(
        await repo.historialReservasPaciente(
          '1',
          filtros: (especialidadId: 99, desde: null, hasta: null, orden: null),
        ),
        isEmpty,
      );
    });
  });

  group('ReservaRepoHttp · errores tipados propagados tal cual (RNF-09)', () {
    // Tabla §7.4: 400/401/404/409/5xx/timeout — NINGÚN catch en el repo.
    test('400 → ErrorDatosInvalidos con el detail del ProblemDetail', () async {
      final repo = repoCon(
        MockClient(
          (p) async => detalleDe(
            400,
            'Datos de reserva inválidos',
            'La hora indicada no corresponde a la grilla del turno.',
          ),
        ),
        ahora: () => ahoraFija,
      );
      final error = await falloEsperado(
        () => repo.confirmarReserva(
            turnoId: 11, fecha: DateTime(2026, 11, 11), hora: '09:10:00'),
        ErrorDatosInvalidos,
      );
      expect(error.mensajeDeBackend,
          'La hora indicada no corresponde a la grilla del turno.');
      expect(error.status, 400);
    });

    test('401 → ErrorSesion con el detail del ProblemDetail', () async {
      final repo = repoCon(
        MockClient(
          (p) async =>
              detalleDe(401, 'No autenticado', 'Token expirado o inválido.'),
        ),
        ahora: () => ahoraFija,
      );
      final error = await falloEsperado(
        () => repo.confirmarReserva(
            turnoId: 11, fecha: DateTime(2026, 11, 11), hora: '09:00:00'),
        ErrorSesion,
      );
      expect(error.mensajeDeBackend, 'Token expirado o inválido.');
      expect(error.status, 401);
    });

    test('404 → ErrorNoEncontrado (turno/fecha/corte RN-06/suspensión)',
        () async {
      final repo = repoCon(
        MockClient(
          (p) async => detalleDe(
            404,
            'Turno no disponible',
            'El turno de hoy ya no admite reservas: no queda tiempo para '
                'presentarse en ventanilla.',
          ),
        ),
        ahora: () => ahoraFija,
      );
      final error = await falloEsperado(
        () => repo.confirmarReserva(
            turnoId: 11, fecha: DateTime(2026, 10, 26), hora: '09:00:00'),
        ErrorNoEncontrado,
      );
      expect(error.mensajeDeBackend,
          'El turno de hoy ya no admite reservas: no queda tiempo para presentarse en ventanilla.');
      expect(error.status, 404);
    });

    test('409 → ErrorConflicto (duplicado/cupo/hora ocupada/pase)', () async {
      final repo = repoCon(
        MockClient(
          (p) async => detalleDe(
            409,
            'No se pudo reservar el turno',
            'Ya tienes una reserva para ese turno en esa fecha.',
          ),
        ),
        ahora: () => ahoraFija,
      );
      final error = await falloEsperado(
        () => repo.confirmarReserva(
            turnoId: 11, fecha: DateTime(2026, 11, 11), hora: '09:00:00'),
        ErrorConflicto,
      );
      expect(error.mensajeDeBackend,
          'Ya tienes una reserva para ese turno en esa fecha.');
      expect(error.status, 409);
    });

    test('500 → ErrorServidor con el detail del ProblemDetail', () async {
      final repo = repoCon(
        MockClient(
          (p) async =>
              detalleDe(500, 'Problema del servidor', 'Falla inesperada.'),
        ),
        ahora: () => ahoraFija,
      );
      final error = await falloEsperado(
        () => repo.listarTurnosHabilitados(),
        ErrorServidor,
      );
      expect(error.mensajeDeBackend, 'Falla inesperada.');
      expect(error.status, 500);
    });

    test('timeout del transporte → ErrorConexion (sin ProblemDetail)',
        () async {
      final repo = repoCon(
        MockClient(
          (p) async => throw TimeoutException('timeout de prueba'),
        ),
        ahora: () => ahoraFija,
      );
      final error = await falloEsperado(
        () => repo.listarTurnosHabilitados(),
        ErrorConexion,
      );
      expect(error.status, null); // sin respuesta del backend: sin status
    });
  });

  group('ReservaRepoHttp · datosDelPaciente (§7.5)', () {
    test('compone nombre, cédula y correo desde GET /api/usuarios/perfil',
        () async {
      http.Request? peticion;
      final repo = repoCon(
        MockClient((p) async {
          peticion = p;
          return respuesta(200, {
            'nombre': 'Ana',
            'apellido': 'Pérez',
            'email': 'ana@example.uy',
            'cedula': '12345678',
            'telefono': null,
          });
        }),
        ahora: () => ahoraFija,
      );

      final datos = await repo.datosDelPaciente();

      expect(peticion!.method, 'GET');
      expect(peticion!.url.path, '/api/usuarios/perfil');
      expect(datos, isNotNull);
      expect(datos!.nombre, 'Ana Pérez');
      expect(datos.cedula, '12345678');
      expect(datos.correo, 'ana@example.uy');
    });

    test('perfil sin cédula → null (no se inventa el dato)', () async {
      final repo = repoCon(
        MockClient((p) async => respuesta(200, {
              'nombre': 'Ana',
              'apellido': 'Pérez',
              'email': 'ana@example.uy',
            })),
        ahora: () => ahoraFija,
      );

      expect(await repo.datosDelPaciente(), isNull);
    });
  });
}
