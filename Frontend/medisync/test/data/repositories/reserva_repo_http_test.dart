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
      expect(catalogo.consultorios.single.nombre, 'PB');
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

  group('ReservaRepoHttp · listarTurnosHabilitados (autocontenido, §7.2)', () {
    test('consulta los consultorios por su cuenta y por cada uno pide '
        '/api/turnos con consultorioId & pagina & tamano & orden', () async {
      final uris = <Uri>[];
      final repo = repoCon(
        MockClient((p) async {
          uris.add(p.url);
          if (p.url.path == '/api/consultorios') {
            return respuesta(
                200, pagina([consultorioJson(2, ubicacion: null)]));
          }
          return respuesta(200, pagina([
            turnoJson(51, dia: 'LUNES', consultorioId: 2),
            turnoJson(
                52, dia: 'LUNES', consultorioId: 2, estado: 'SUSPENDIDO_TEMPORAL'),
          ]));
        }),
        ahora: () => ahoraFija,
      );

      final turnos = await repo.listarTurnosHabilitados();

      expect(uris.first.path, '/api/consultorios');
      expect(uris.first.queryParameters['page'], '0');
      expect(uris.first.queryParameters['size'], '100');
      expect(uris.last.path, '/api/turnos');
      expect(uris.last.queryParameters['consultorioId'], '2');
      expect(uris.last.queryParameters['pagina'], '0');
      expect(uris.last.queryParameters['tamano'], '100');
      expect(uris.last.queryParameters['orden'], 'id,asc');
      // Juntura + filtro SOLO de presentación: solo el HABILITADO queda.
      expect(turnos, hasLength(1));
      expect(turnos.single.id, 51);
      expect(turnos.single.estado, EstadoTurno.HABILITADO);
      expect(turnos.single.diaSemana, DiaSemana.LUNES);
      expect(turnos.single.horaInicio, '09:00:00');
      expect(turnos.single.horaFin, '12:00:00');
      expect(turnos.single.capacidadMaxima, 12);
      // Sin nombres inventados (§7.2.3): el TurnoDTO viaja solo con IDs.
      expect(turnos.single.nombreMedico, isNull);
      expect(turnos.single.nombreEspecialidad, isNull);
      expect(turnos.single.nombreConsultorio, isNull);
    });

    test('itera MULTIPLES consultorios, uno por uno, en el orden del catálogo',
        () async {
      final consultoriosPedidos = <String>[];
      final repo = repoCon(
        MockClient((p) async {
          if (p.url.path == '/api/consultorios') {
            return respuesta(200, pagina([
              consultorioJson(1, ubicacion: 'a'),
              consultorioJson(2, ubicacion: 'b'),
            ]));
          }
          consultoriosPedidos.add(p.url.queryParameters['consultorioId']!);
          return respuesta(200, pagina(<Map<String, Object?>>[]));
        }),
        ahora: () => ahoraFija,
      );

      final turnos = await repo.listarTurnosHabilitados();

      expect(consultoriosPedidos, ['1', '2']);
      expect(turnos, isEmpty);
    });

    test('si totalElementos > 100 itera pagina=1, 2, … hasta agotar', () async {
      // Consultorio único con 150 turnos habilitados: dos llamadas.
      final paginasPedidas = <String>[];
      Map<String, Object?> turnoDe(int id) => turnoJson(
            id,
            dia: 'MARTES',
            consultorioId: 1,
            horasDisponibles: const [],
          );
      final repo = repoCon(
        MockClient((p) async {
          if (p.url.path == '/api/consultorios') {
            return respuesta(200, pagina([consultorioJson(1, ubicacion: 'x')]));
          }
          paginasPedidas.add(p.url.queryParameters['pagina']!);
          if (p.url.queryParameters['pagina'] == '0') {
            final primera = [for (var i = 0; i < 100; i++) turnoDe(i)];
            return respuesta(200, pagina(primera, total: 150));
          }
          final segunda = [for (var i = 100; i < 150; i++) turnoDe(i)];
          return respuesta(200, pagina(segunda, total: 150));
        }),
        ahora: () => ahoraFija,
      );

      final turnos = await repo.listarTurnosHabilitados();

      expect(paginasPedidas, ['0', '1']);
      expect(turnos, hasLength(150));
      expect(turnos.first.id, 0);
      expect(turnos.last.id, 149);
    });

    test('fixture extra (divergencia de shape para P4): respuesta SIN '
        'totalElementos → se trata como UNA sola página (sin segundas '
        'consultas)', () async {
      // El doc de `_todasLasPaginas` promete: `PagedResponse` sin la clave
      // `totalElementos` (shape parcial en discusión con P4) NO se repagina
      // — tolerancia al shape: lo que llega en `contenido` queda como la
      // página completa. Se cubre con contador de requests: exactamente 1.
      var llamadasTurnos = 0;
      final repo = repoCon(
        MockClient((p) async {
          if (p.url.path == '/api/consultorios') {
            return respuesta(200, pagina([consultorioJson(1, ubicacion: 'u')]));
          }
          llamadasTurnos += 1;
          // Fixture: SIN 'totalElementos' — solo 'contenido'.
          return respuesta(200, {
            'contenido': [turnoJson(61, dia: 'MIERCOLES', consultorioId: 1)],
          });
        }),
        ahora: () => ahoraFija,
      );

      final turnos = await repo.listarTurnosHabilitados();

      expect(llamadasTurnos, 1, reason: 'sin totalElementos NO se repagina');
      expect(turnos, hasLength(1));
      expect(turnos.single.id, 61);
      expect(turnos.single.estado, EstadoTurno.HABILITADO);
    });

    test('un consultorio fallando (500) PROPAGA el error completo: nada se '
        'consume por espacio (§7.2.4)', () async {
      final repo = repoCon(
        MockClient((p) async {
          if (p.url.path == '/api/consultorios') {
            return respuesta(200, pagina([
              consultorioJson(1, ubicacion: 'a'),
              consultorioJson(2, ubicacion: 'b'),
            ]));
          }
          if (p.url.queryParameters['consultorioId'] == '1') {
            return respuesta(500, {
              'detail': 'Ocurrió un problema del servidor interno.',
            });
          }
          return respuesta(200, pagina(<Map<String, Object?>>[]));
        }),
        ahora: () => ahoraFija,
      );

      final error = await falloEsperado(
        () => repo.listarTurnosHabilitados(),
        ErrorServidor,
      );
      expect(error.mensajeDeBackend, 'Ocurrió un problema del servidor interno.');
      expect(error.status, 500);
    });
  });

  group('ReservaRepoHttp · horariosDeTurno (§7.3 — horasDisponibles por fecha)',
      () {
    test('llama una vez por cada fecha del horizonte del DíaSemana (con '
        '?fecha=), mapea horas a «HH:mm» y numera índice+1', () async {
      final queries = <Map<String, String>>[];
      final repo = repoCon(
        MockClient((p) async {
          queries.add(Map<String, String>.of(p.url.queryParameters));
          // Desorden a propósito: el repo debe ordenar por hora.
          return respuesta(200, pagina([
            turnoJson(
              11,
              dia: 'MIERCOLES',
              consultorioId: 3,
              horasDisponibles: const ['10:30:00', '09:00:00', '11:15:00'],
            ),
          ]));
        }),
        ahora: () => ahoraFija,
      );

      final dias = await repo.horariosDeTurno(turnoDeAgenda());

      // Query EXACTA por CADA fecha del horizonte (§7.3): `consultorioId`
      // obligatorio, paginación en español con `pagina/tamano/orden` (fijo,
      // una sola página de consulta — el `tamano` ≤ 100 es la máx) y la
      // `fecha?` del día — sin NINGÚN parámetro de más.
      final fechasEsperadas = ['2026-10-28', '2026-11-04', '2026-11-11', '2026-11-18'];
      for (var i = 0; i < fechasEsperadas.length; i++) {
        expect(
          queries[i],
          {
            'consultorioId': '3',
            'fecha': fechasEsperadas[i],
            'pagina': '0',
            'tamano': '100',
            'orden': 'id,asc',
          },
          reason: 'query del turno-11 en la llamada $i '
              '(fecha ${fechasEsperadas[i]})',
        );
      }
      expect(queries, hasLength(4)); // una llamada por fecha, nada extra
      expect(dias.map((d) => d.fecha), [
        DateTime(2026, 10, 28),
        DateTime(2026, 11, 4),
        DateTime(2026, 11, 11),
        DateTime(2026, 11, 18),
      ]);
      // Grupo único, ordenado por hora; horas SIN segundos.
      final grupo = dias.first.grupos.single;
      expect(grupo.consultorioId, 3);
      expect(grupo.consultorio, isNull); // independiente del catálogo (§7.3)
      expect(
        grupo.horarios.map((h) => h.hora).toList(),
        ['09:00', '10:30', '11:15'],
      );
      // `numero` = índice+1 SOLO presentacional (sin semántica de
      // numeroEnTurno del POST).
      expect(grupo.horarios.map((h) => h.numero).toList(), [1, 2, 3]);
      expect(dias.first.total, 3);
    });

    test('horas ya pasadas de hoy (≤ ahora) se OCULTAN: solo presentación '
        '(el corte 15 min lo hizo el backend)', () async {
      final repo = repoCon(
        MockClient((p) async {
          final fecha = p.url.queryParameters['fecha']!;
          if (fecha == '2026-10-26') {
            // HOY (lunes fijo 26/10 08:00): el backend devolvió TODO el
            // rango, incluidas horas ya pasadas (la agenda fue pedida
            // antes); el repo las oculta a PRESENTAR.
            return respuesta(200, pagina([
              turnoJson(
                11,
                dia: 'LUNES',
                consultorioId: 3,
                horasDisponibles: const ['06:00:00', '08:00:00', '09:30:00'],
              ),
            ]));
          }
          // Los otros lunes del horizonte ya llegan con horas futuras.
          return respuesta(200, pagina([
            turnoJson(11,
                dia: 'LUNES', consultorioId: 3, horasDisponibles: const [
              '09:00:00',
            ]),
          ]));
        }),
        ahora: () => ahoraFija,
      );

      final dias = await repo.horariosDeTurno(turnoDeAgenda(dia: 'LUNES'));

      // 06:00 y 08:00 ≤ 08:00 de HOY se quitan; queda 09:30 con número 1
      // (índice+1 sobre lo PRESENTABLE). El resto de los lunes quedan.
      expect(dias.map((d) => d.fecha), [
        DateTime(2026, 10, 26),
        DateTime(2026, 11, 2),
        DateTime(2026, 11, 9),
        DateTime(2026, 11, 16),
      ]);
      expect(dias.first.grupos.single.horarios.single.hora, '09:30');
      expect(dias.first.grupos.single.horarios.single.numero, 1);
      expect(dias.first.total, 1);
      expect(dias.last.grupos.single.horarios.single.hora, '09:00');
    });

    test('fecha sin turno o con horasDisponibles nula/vacía → fecha AUSENTE '
        '(D-4: la fecha muere sin erigir tarjeta)', () async {
      final repo = repoCon(
        MockClient((p) async {
          final fecha = p.url.queryParameters['fecha']!;
          if (fecha == '2026-10-28') {
            // El turno NO aparece (suspensión/agotado/shape parcial).
            return respuesta(200,
                pagina([turnoJson(999, dia: 'MIERCOLES', consultorioId: 3)]));
          }
          if (fecha == '2026-11-04') {
            return respuesta(200, pagina([
              {
                ...turnoJson(11, dia: 'MIERCOLES', consultorioId: 3),
                'horasDisponibles': null,
              },
            ]));
          }
          if (fecha == '2026-11-11') {
            return respuesta(200, pagina([
              {
                ...turnoJson(11, dia: 'MIERCOLES', consultorioId: 3),
                'horasDisponibles': <String>[],
              },
            ]));
          }
          // 18/11: sí hay horarios → única fecha de la agenda.
          return respuesta(200, pagina([
            turnoJson(11, dia: 'MIERCOLES', consultorioId: 3),
          ]));
        }),
        ahora: () => ahoraFija,
      );

      final dias = await repo.horariosDeTurno(turnoDeAgenda());

      expect(dias.map((d) => d.fecha), [DateTime(2026, 11, 18)]);
    });

    test('agenda vacía (todas las fechas sin horarios) devuelve []', () async {
      final repo = repoCon(
        MockClient(
            (p) async => respuesta(200, pagina(<Map<String, Object?>>[]))),
        ahora: () => ahoraFija,
      );

      expect(await repo.horariosDeTurno(turnoDeAgenda()), isEmpty);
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
            'Ya tiene una reserva para ese turno en esa fecha.',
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
          'Ya tiene una reserva para ese turno en esa fecha.');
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
    test('devuelve null SIN hacer ninguna llamada HTTP', () async {
      var llamadas = 0;
      final repo = repoCon(
        MockClient((p) async {
          llamadas += 1;
          return respuesta(200, pagina(<Map<String, Object?>>[]));
        }),
        ahora: () => ahoraFija,
      );

      final datos = await repo.datosDelPaciente();

      expect(datos, isNull);
      expect(llamadas, 0, reason: 'CERO llamadas: el stub de sesión no '
          'alimenta datos del paciente todavía.');
    });
  });
}
