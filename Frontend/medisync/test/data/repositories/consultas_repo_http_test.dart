// Tests del `ConsultasRepoHttp` (plan Móvil 7 §6 M2, RF-12/RF-13/RF-35)
// con el `MockClient` de `http.testing` — misma plantilla de
// `reserva_repo_http_test.dart` (queries EXACTAS capturadas,
// `PagedResponse` de `contenido`, errores del ProblemDetail propagados tal
// cual, y `falloEsperado` para asertar el TIPO del `ApiError`).
//
// Cobertura del plan: query de listado con filtros (`pagina/tamano`,
// `especialidadId`, rango de fechas y orden; SIN `pacienteId`), drenaje
// multi-página + guard de página vacía, mapeo
// al modelo de M1 (`traeHora false`), detalle (path exacto + mapeo +
// 404 tal cual), notificaciones (drenaje, mensaje del más reciente, vacío
// ⇒ null (quedá reconsultable), bandera SOLO al entregar mensaje; fallo ⇒ no marca
// y el siguiente re-consulta) y 401/5xx/timeout de la tabla de errores.
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/consultas_repo_http.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/filtro_historia_clinica.dart';

const urlBase = 'http://backend.local';

ApiClient apiCon(http.Client clienteHttp) => ApiClient(
  tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
  baseUrl: urlBase,
  cliente: clienteHttp,
);

ConsultasRepoHttp repoCon(http.Client clienteHttp) =>
    ConsultasRepoHttp(apiCon(clienteHttp));

Map<String, Object?> pagina(
  List<Map<String, Object?>> contenido, {
  int total = -1,
}) => {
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

// ---------------------------------------------------------------------------
// Fixtures — shapes REALES de los records Java (ficha F1, camelCase):
// ConsultaResumenDTO / ConsultaDetalleDTO / NotificacionDTO.
// ---------------------------------------------------------------------------

Map<String, Object?> resumenJson(
  int id, {
  String fecha = '2026-11-02',
  String? diagnostico,
}) => {
  'id': id,
  'fecha': fecha,
  'nombreMedico': 'Médico $id',
  'especialidad': 'Especialidad de $id',
  'diagnostico': diagnostico,
};

Map<String, Object?> detalleJson(int id) => {
  'id': id,
  'reservaId': 5000 + id,
  'fecha': '2026-11-02',
  'medico': {'id': 5, 'nombre': 'Orlando', 'apellido': 'Fernández'},
  'especialidad': {'id': 1, 'nombre': 'Terapia', 'requierePase': false},
  'motivoConsulta': 'Motivo del detalle $id.',
  'diagnostico': 'Diagnóstico del detalle $id.',
  'tratamientoIndicado': 'Tratamiento del detalle $id.',
  'instruccionesSeguimiento': 'Instrucciones del detalle $id.',
  'otrosDatos': 'Observaciones (descartadas, §8.5).',
};

Map<String, Object?> notificacionJson(int id, String mensaje) => {
  'id': id,
  'mensaje': mensaje,
  'fechaEnvio': '2026-11-0${(id % 9) + 1}T09:00:00',
};

void main() {
  group('ConsultasRepoHttp · listado (RF-12 §5.1)', () {
    test(
      'query default envía orden DESC y paginación, sin pacienteId',
      () async {
        final uris = <Uri>[];
        final repo = repoCon(
          MockClient((p) async {
            uris.add(p.url);
            return respuesta(200, pagina([resumenJson(101)]));
          }),
        );

        await repo.obtenerConsultasPaciente('pac-01');
        // El parámetro pacienteId NO viaja jamás (solo alimenta al mock).
        expect(uris, hasLength(1));
        expect(uris.single.path, '/api/historia-clinica/mia');
        expect(uris.single.queryParameters, {
          'orden': 'DESC',
          'pagina': '0',
          'tamano': '100',
        });
      },
    );

    test(
      'envía especialidad, rango de fechas y orden ASC en todas las páginas',
      () async {
        final queries = <Map<String, String>>[];
        final repo = repoCon(
          MockClient((request) async {
            queries.add(request.url.queryParameters);
            return respuesta(200, pagina([resumenJson(1)]));
          }),
        );

        await repo.obtenerConsultasPaciente(
          'pac-01',
          especialidadId: 7,
          desde: DateTime(2026, 10, 2, 12),
          hasta: DateTime(2026, 11, 4, 18),
          orden: OrdenConsultasHistoria.ascendente,
        );

        expect(queries, [
          {
            'especialidadId': '7',
            'desde': '2026-10-02',
            'hasta': '2026-11-04',
            'orden': 'ASC',
            'pagina': '0',
            'tamano': '100',
          },
        ]);
      },
    );

    test(
      'drenaje multi-página repite `pagina/tamano` en cada ciclo y junta '
      'el contenido EN ORDEN DE LLEGADA (el backend manda desc — sin re-sort)',
      () async {
        final queriesVistas = <Map<String, String>>[];
        final repo = repoCon(
          MockClient((p) async {
            queriesVistas.add(p.url.queryParameters);
            final numero = queriesVistas.length - 1;
            if (numero == 0) {
              return respuesta(
                200,
                pagina([resumenJson(3), resumenJson(1)], total: 3),
              );
            }
            return respuesta(200, pagina([resumenJson(2)], total: 3));
          }),
        );

        final consultas = await repo.obtenerConsultasPaciente('pac-01');

        // NIT-2 (revisión): la query COMPLETA va en CADA repetición del
        // ciclo — página 0 Y página 1 con `tamano=100` y el orden.
        expect(queriesVistas, [
          {'orden': 'DESC', 'pagina': '0', 'tamano': '100'},
          {'orden': 'DESC', 'pagina': '1', 'tamano': '100'},
        ]);
        // El orden ENTREGADO se respeta (3, 1, 2 — no re-ordenado).
        expect(consultas.map((c) => c.id), ['3', '1', '2']);
      },
    );

    test('guard de página vacía: un totalElementos mentiroso (999) NO cuelga '
        'el drenaje — una página vacía corta el ciclo', () async {
      var llamadas = 0;
      final repo = repoCon(
        MockClient((p) async {
          llamadas++;
          if (llamadas == 1) {
            return respuesta(
              200,
              pagina([resumenJson(101, diagnostico: null)], total: 999),
            );
          }
          // totalElementos mentiroso: el backend devuelve vacío pero el
          // drenaje NO debe volver a preguntar más de una vez más.
          return respuesta(200, pagina(<Map<String, Object?>>[]));
        }),
      );

      final consultas = await repo.obtenerConsultasPaciente('pac-01');

      expect(llamadas, 2, reason: 'guard: la vacía corta');
      expect(consultas, hasLength(1));
    });

    test('mapea vía los modelos M1: id numérico → String, `traeHora false`, '
        'nombres resueltos por el backend (cero contexto)', () async {
      final repo = repoCon(
        MockClient(
          (p) async => respuesta(
            200,
            pagina([
              {
                'id': 74921,
                'fecha': '2026-10-25',
                'nombreMedico': 'Dra. Elena Vignolo',
                'especialidad': 'Cardiología',
                'diagnostico': 'Evolución favorable.',
              },
              {
                'id': 73152,
                'fecha': '2026-10-11',
                'nombreMedico': null,
                'especialidad': null,
                'diagnostico': null,
              },
            ]),
          ),
        ),
      );

      final consultas = await repo.obtenerConsultasPaciente('pac-01');

      expect(consultas, hasLength(2));
      final primera = consultas[0];
      expect(primera.id, '74921'); // Long → String
      expect(primera.fecha, DateTime(2026, 10, 25)); // LocalDate → local
      expect(primera.traeHora, isFalse); // SIN hora inventada (§5.2)
      expect(primera.medico, 'Dra. Elena Vignolo');
      expect(primera.especialidad, 'Cardiología');
      expect(primera.diagnostico, 'Evolución favorable.');
      expect(primera.motivo, isNull); // el resumen NO los trae
      expect(primera.tratamiento, isNull);
      expect(primera.instrucciones, isNull);
      expect(primera.pacienteId, ''); // §5.2: nadie lo lee del listado
      // Fallbacks del modelo M1 para los null del backend.
      final segunda = consultas[1];
      expect(segunda.medico, 'Médico');
      expect(segunda.especialidad, 'Consulta Médica');
      expect(segunda.tieneDetallesClinicos, isFalse);
    });

    test('listarEspecialidades reutiliza el catálogo HTTP real', () async {
      final uris = <Uri>[];
      final repo = repoCon(
        MockClient((request) async {
          uris.add(request.url);
          return respuesta(200, {
            'contenido': [
              {
                'id': 7,
                'nombre': 'Cardiología',
                'descripcion': 'Salud cardiovascular',
                'requierePase': false,
              },
            ],
            'pagina': 0,
            'tamano': 100,
            'totalElementos': 1,
          });
        }),
      );

      final especialidades = await repo.listarEspecialidades();

      expect(uris.single.path, '/api/especialidades');
      expect(especialidades.single.id, 7);
      expect(especialidades.single.nombre, 'Cardiología');
    });

    test(
      'listado vacío → [] sin excepción (apenas drena la página 0)',
      () async {
        var llamadas = 0;
        final repo = repoCon(
          MockClient((p) async {
            llamadas++;
            return respuesta(200, pagina(<Map<String, Object?>>[]));
          }),
        );

        expect(await repo.obtenerConsultasPaciente('pac-01'), isEmpty);
        expect(llamadas, 1);
      },
    );
  });

  group('ConsultasRepoHttp · detalleConsulta (RF-13 §5.1)', () {
    test(
      'GET /api/consultas/{id} con el id EN EL PATH (url-encoded, sin '
      'query) y mapeo completo campo a campo (con los descartes §8.5)',
      () async {
        final uris = <Uri>[];
        final repo = repoCon(
          MockClient((p) async {
            uris.add(p.url);
            return respuesta(200, detalleJson(7));
          }),
        );

        final detalle = await repo.detalleConsulta('7');

        expect(uris, hasLength(1));
        expect(uris.single.path, '/api/consultas/7');
        expect(uris.single.queryParameters, isEmpty);
        // ConsultaDetalleDTO → ConsultaClinica campo a campo (M1).
        expect(detalle.id, '7');
        expect(detalle.traeHora, isFalse); // SIEMPRE LocalDate
        expect(detalle.fecha, DateTime(2026, 11, 2));
        expect(detalle.medico, 'Orlando Fernández'); // MedicoResumen nested
        expect(detalle.especialidad, 'Terapia');
        expect(detalle.motivo, 'Motivo del detalle 7.');
        expect(detalle.diagnostico, 'Diagnóstico del detalle 7.');
        expect(detalle.tratamiento, 'Tratamiento del detalle 7.');
        expect(detalle.instrucciones, 'Instrucciones del detalle 7.');
        expect(detalle.pacienteId, '');
      },
    );

    test(
      'id NOT parseable-num también viaja al path tal cual (tolerante)',
      () async {
        final uris = <Uri>[];
        final repo = repoCon(
          MockClient((p) async {
            uris.add(p.url);
            return detalleDe(404, 'Consulta no encontrada', 'No existe.');
          }),
        );

        await falloEsperado(
          () => repo.detalleConsulta('no-soy-un-id'),
          ErrorNoEncontrado,
        );
        expect(uris.single.path, '/api/consultas/no-soy-un-id');
      },
    );

    test('404 de ajena/inexistente → ErrorNoEncontrado con el detail tal '
        'cual (RNF-09, banner POR tarjeta en M3)', () async {
      final repo = repoCon(
        MockClient(
          (p) async => detalleDe(
            404,
            'Consulta no encontrada',
            'La consulta no existe o no es de tu titularidad.',
          ),
        ),
      );

      final error = await falloEsperado(
        () => repo.detalleConsulta('7'),
        ErrorNoEncontrado,
      );
      expect(
        error.mensajeDeBackend,
        'La consulta no existe o no es de tu titularidad.',
      );
      expect(error.status, 404);
    });
  });

  group('ConsultasRepoHttp · notificaciones (RF-35 §5.3)', () {
    test('drena multi-página y devuelve el `mensaje` de la MÁS RECIENTE (el '
        'primero de la 1ª página — el backend ya manda desc)', () async {
      final queriesVistas = <Map<String, String>>[];
      final repo = repoCon(
        MockClient((p) async {
          queriesVistas.add(p.url.queryParameters);
          if (queriesVistas.length == 1) {
            return respuesta(
              200,
              pagina([
                notificacionJson(9, 'Nueva consulta registrada — la recién.'),
                notificacionJson(8, 'La anterior.'),
              ], total: 3),
            );
          }
          return respuesta(
            200,
            pagina([notificacionJson(7, 'La más vieja.')], total: 3),
          );
        }),
      );

      final mensaje = await repo.marcarNotificacionLeida('pac-01');

      // NIT-2: query completa por página (tamano=100 en la 1ª Y 2ª).
      expect(queriesVistas, [
        {'pagina': '0', 'tamano': '100'},
        {'pagina': '1', 'tamano': '100'},
      ]);
      expect(mensaje, 'Nueva consulta registrada — la recién.');
    });

    test('sin notificaciones → null y la instancia QUEDA RECONSULTABLE (M2: '
        'la bandera solo se marca al ENTREGAR mensaje — avisos nuevos '
        'registrados entre medio SI se entregan)', () async {
      var llamadas = 0;
      var llegoAviso = false;
      final repo = repoCon(
        MockClient((p) async {
          llamadas++;
          if (!llegoAviso) {
            return respuesta(200, pagina(<Map<String, Object?>>[]));
          }
          return respuesta(
            200,
            pagina([notificacionJson(9, 'Aviso registrado después.')]),
          );
        }),
      );

      // 1ª lectura con el drenaje vacío: null SIN marcar bandera.
      expect(await repo.marcarNotificacionLeida('pac-01'), isNull);
      expect(llamadas, 1);

      // La 2ª SÍ re-consulta (la bandera no marcó) — y si el backend
      // ahora trae un aviso nuevo, se entrega de vivo.
      llegoAviso = true;
      expect(
        await repo.marcarNotificacionLeida('pac-01'),
        'Aviso registrado después.',
      );
      expect(llamadas, 2);
    });

    test('bandera de INSTANCIA (§5.3, paridad con el mock): la 2ª llamada NO '
        'toca HTTP y sigue devolviendo null', () async {
      var llamadas = 0;
      final repo = repoCon(
        MockClient((p) async {
          llamadas++;
          return respuesta(
            200,
            pagina([notificacionJson(9, 'Mensaje una sola vez.')]),
          );
        }),
      );

      expect(
        await repo.marcarNotificacionLeida('pac-01'),
        'Mensaje una sola vez.',
      );
      expect(llamadas, 1);

      // La 2ª (misma instancia): null SIN re-consulta.
      expect(await repo.marcarNotificacionLeida('pac-01'), isNull);
      expect(await repo.marcarNotificacionLeida('pac-01'), isNull);
      expect(llamadas, 1, reason: 'la bandera evita re-consultar');
    });

    test(
      'la 1ª llamada que FALLA NO marca la bandera: el ApiError escapa tal '
      'cual y la SIGUIENTE re-consulta de vivo (reintentar de la UI)',
      () async {
        var llamadas = 0;
        var backendRoto = true; // la 1ª llamada del caso arranca ROTA
        final repo = repoCon(
          MockClient((p) async {
            llamadas++;
            if (backendRoto) {
              return detalleDe(503, 'Servidor', 'Notificaciones caídas.');
            }
            return respuesta(
              200,
              pagina([notificacionJson(9, 'Pendiente real.')]),
            );
          }),
        );

        await falloEsperado(
          () => repo.marcarNotificacionLeida('pac-01'),
          ErrorServidor,
        );
        expect(llamadas, 1);

        backendRoto = false;
        // La llamada nueva tras el fallo SÍ re-consulta (bandera NO marcada).
        expect(await repo.marcarNotificacionLeida('pac-01'), 'Pendiente real.');
        expect(llamadas, 2);
      },
    );
  });

  group('ConsultasRepoHttp · errores tipados propagados tal cual (RNF-09)', () {
    test('401 → ErrorSesion con el detail del ProblemDetail', () async {
      final repo = repoCon(
        MockClient(
          (p) async => detalleDe(401, 'No autenticado', 'Sesión expirada.'),
        ),
      );

      final error = await falloEsperado(
        () => repo.obtenerConsultasPaciente('pac-01'),
        ErrorSesion,
      );
      expect(error.mensajeDeBackend, 'Sesión expirada.');
      expect(error.status, 401);
    });

    test('403 (perfil no paciente) → ErrorSesion en el LISTADO', () async {
      final repo = repoCon(
        MockClient(
          (p) async => detalleDe(403, 'Prohibido', 'Tu perfil no es paciente.'),
        ),
      );

      await falloEsperado(
        () => repo.obtenerConsultasPaciente('pac-01'),
        ErrorSesion,
      );
    });

    test(
      '500 → ErrorServidor con el detail (listado y detalle igual)',
      () async {
        final lista = repoCon(
          MockClient((p) async => detalleDe(500, 'Servidor', 'Falla general.')),
        );
        final errorLista = await falloEsperado(
          () => lista.obtenerConsultasPaciente('pac-01'),
          ErrorServidor,
        );
        expect(errorLista.mensajeDeBackend, 'Falla general.');

        final detalleStatus = repoCon(
          MockClient(
            (p) async => detalleDe(500, 'Servidor', 'Falla del detalle.'),
          ),
        );
        final errorDetalle = await falloEsperado(
          () => detalleStatus.detalleConsulta('7'),
          ErrorServidor,
        );
        expect(errorDetalle.mensajeDeBackend, 'Falla del detalle.');
      },
    );

    test(
      'timeout del transporte → ErrorConexion (sin ProblemDetail)',
      () async {
        final repo = repoCon(
          MockClient((p) async => throw TimeoutException('timeout de prueba')),
        );

        final error = await falloEsperado(
          () => repo.obtenerConsultasPaciente('pac-01'),
          ErrorConexion,
        );
        expect(error.status, null);
      },
    );
  });
}
