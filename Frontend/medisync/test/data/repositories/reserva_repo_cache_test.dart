// Tests del decorator `ReservaRepoConCacheCatalogo` — plan-movil-7 §3 M3
// (caché local del catálogo de reserva, CU 2.2). Cubren los 8 casos de la
// tabla §M3 con la semántica real de `lib/data/repositories/reserva_repo_cache.dart`:
//
//  1. primera lectura sin caché → origen + sobre persistido + catálogo 1:1;
//  2. caché FRESCO → 0 llamadas HTTP y respuesta idéntica al sobre;
//  3. caché STALE → se sirve YA y dispara UNA revalidación de fondo que
//     reescribe el sobre (D4, stale-while-revalidate);
//  4. caché STALE + origen caído en el refresco → la llamada completa con el
//     cache y el fallo SOLO se loggea (D5, único silencio permitido);
//  5. sin caché + ServerError → el `ApiError` propaga tal cual (RNF-09) y no
//     se persiste nada;
//  6. caché corrupto (JSON roto o shape inválido) → se borra, delega al
//     origen y se repersiste (D8, validación estricta sin defaults);
//  7. forma v1 del sobre (clave literal + round-trip inverso) y TTL con el
//     reloj inyectable (edad == ttl es fresco; +1 ms es stale);
//  8. el resto de métodos delega 1:1 SIN tocar persistencia (D2: turnos e
//     historial son datos vivos que NUNCA se cachean).
//
// El origen es el `ReservaRepoHttp` REAL sobre `MockClient` (patrón exacto de
// `reserva_repo_http_test.dart`) con reloj fijo 26/10/2026 08:00; el almacén
// es el fake en memoria `AlmacenLocalEnMemoria` (sin backend del plugin). Los
// modelos `Referencia*` no tienen `==`: se aserta campo a campo y el orden.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:medisync/data/repositories/almacen_local.dart';
import 'package:medisync/data/repositories/reserva_repo_cache.dart';
import 'package:medisync/data/repositories/reserva_repo_http.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/domain/models/turno.dart';

import 'almacen_local_en_memoria.dart';

const urlBase = 'http://backend.local';

/// Clave VERSIONADA del sobre (D4): el decorator la usa tal cual.
const claveCache = 'medisync.cache.catalogo_reserva.v1';

/// Reloj fijo determinista: lunes 26/10/2026 08:00 (mismo instante que el
/// resto de la suite del CU 2.2).
final ahoraFija = DateTime(2026, 10, 26, 8, 0);

ApiClient apiCon(http.Client clienteHttp) => ApiClient(
  tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
  baseUrl: urlBase,
  cliente: clienteHttp,
);

/// Arma el decorator con el origen HTTP REAL y el mismo reloj inyectable en
/// ambos (el del decorator manda para el TTL; el del origen solo importa en
/// `horariosDeTurno`).
ReservaRepoConCacheCatalogo decoradorCon(
  http.Client clienteHttp, {
  required AlmacenLocal almacen,
  Duration ttl = const Duration(hours: 24),
  required DateTime Function() ahora,
}) => ReservaRepoConCacheCatalogo(
  origen: ReservaRepoHttp(apiCon(clienteHttp), ahora: ahora),
  almacen: almacen,
  ttl: ttl,
  ahora: ahora,
);

// ---------------------------------------------------------------------------
// Fixtures: PagedResponse real (`{contenido, totalElementos}`) con datos
// GENÉRICOS (sin nombres de mockup). Consultorio sin `ubicacion` → el HTTP
// genera «Consultorio N»; el sobre guarda ese nombre YA decodificado.
// ---------------------------------------------------------------------------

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

http.Response errorDeServidor([int status = 500]) => respuesta(status, {
  'type': 'about:blank',
  'title': 'Problema del servidor',
  'detail': 'Ocurrió un problema del servidor interno.',
  'status': status,
});

final catalogoEspecialidadesBase = <Map<String, Object?>>[
  {'id': 1, 'nombre': 'Especialidad A', 'requierePase': false},
  {'id': 2, 'nombre': 'Especialidad B', 'requierePase': true},
];

final catalogoConsultoriosBase = <Map<String, Object?>>[
  // Sin `ubicacion`: el HTTP presenta «Consultorio 1».
  {'id': 1, 'numero': 1, 'piso': 1},
  {'id': 2, 'numero': 2, 'piso': 1, 'ubicacion': 'Sede central'},
];

final especialidadesBaseEsperadas = <(int, String, bool)>[
  (1, 'Especialidad A', false),
  (2, 'Especialidad B', true),
];

final consultoriosBaseEsperados = <(int, String)>[
  (1, 'Consultorio 1'),
  (2, 'Consultorio 2'),
];

/// Sobre VIEJO (datos distintos del origen) para los casos 2/3/4: si la
/// respuesta sale con estos nombres, salió del caché y no del HTTP.
const especialidadesViejas = <Map<String, Object?>>[
  {'id': 9, 'nombre': 'Especialidad vieja', 'requierePase': false},
];

const consultoriosViejos = <Map<String, Object?>>[
  {'id': 9, 'nombre': 'Consultorio viejo'},
];

final especialidadesViejasEsperadas = <(int, String, bool)>[
  (9, 'Especialidad vieja', false),
];

final consultoriosViejosEsperados = <(int, String)>[(9, 'Consultorio viejo')];

String sobreJson({
  required DateTime guardado,
  List<Map<String, Object?>> especialidades = especialidadesViejas,
  List<Map<String, Object?>> consultorios = consultoriosViejos,
}) => jsonEncode({
  'guardadoISO': guardado.toIso8601String(),
  'especialidades': especialidades,
  'consultorios': consultorios,
});

final sobreViejoJson = sobreJson(guardado: ahoraFija);

/// Backend de catálogo controlable: contadores por ruta y modos de error que
/// se pueden encender DESPUÉS de preparar el sobre (casos 4 y 5).
class BackendCatalogo {
  BackendCatalogo({
    List<Map<String, Object?>>? especialidades,
    List<Map<String, Object?>>? consultorios,
  }) : especialidades = List.of(especialidades ?? catalogoEspecialidadesBase),
       consultorios = List.of(consultorios ?? catalogoConsultoriosBase);

  List<Map<String, Object?>> especialidades;
  List<Map<String, Object?>> consultorios;

  int? statusErrorEspecialidades;
  int? statusErrorConsultorios;
  bool timeoutEspecialidades = false;
  bool timeoutConsultorios = false;

  int llamadasEspecialidades = 0;
  int llamadasConsultorios = 0;

  MockClient get cliente => MockClient((peticion) async {
    if (peticion.url.path == '/api/especialidades') {
      llamadasEspecialidades++;
      if (timeoutEspecialidades) {
        throw TimeoutException('timeout de prueba');
      }
      final status = statusErrorEspecialidades;
      if (status != null) return errorDeServidor(status);
      return respuesta(200, pagina(especialidades));
    }
    if (peticion.url.path == '/api/consultorios') {
      llamadasConsultorios++;
      if (timeoutConsultorios) {
        throw TimeoutException('timeout de prueba');
      }
      final status = statusErrorConsultorios;
      if (status != null) return errorDeServidor(status);
      return respuesta(200, pagina(consultorios));
    }
    throw StateError(
      'Ruta inesperada en el backend de catálogo: ${peticion.url}',
    );
  });
}

// ---------------------------------------------------------------------------
// Aserciones campo a campo (los modelos NO tienen `==`).
// ---------------------------------------------------------------------------

void esperarCatalogo(
  CatalogoReserva catalogo, {
  required List<(int, String, bool)> especialidades,
  required List<(int, String)> consultorios,
}) {
  expect(catalogo.especialidades, hasLength(especialidades.length));
  for (var i = 0; i < especialidades.length; i++) {
    final (id, nombre, requierePase) = especialidades[i];
    expect(catalogo.especialidades[i].id, id);
    expect(catalogo.especialidades[i].nombre, nombre);
    expect(catalogo.especialidades[i].requierePase, requierePase);
  }
  expect(catalogo.consultorios, hasLength(consultorios.length));
  for (var i = 0; i < consultorios.length; i++) {
    final (id, nombre) = consultorios[i];
    expect(catalogo.consultorios[i].id, id);
    expect(catalogo.consultorios[i].nombre, nombre);
  }
}

Map<Object?, Object?> mapaDe(Object? valor) =>
    Map<Object?, Object?>.from(valor! as Map);

Future<Map<String, Object?>> leerSobre(AlmacenLocalEnMemoria almacen) async {
  final crudo = await almacen.leer(claveCache);
  expect(crudo, isNotNull, reason: 'se esperaba un sobre en $claveCache');
  return Map<String, Object?>.from(jsonDecode(crudo!) as Map);
}

/// Valida el shape v1 EXACTO del sobre (D4): claves del sobre, timestamp
/// parseable y productos ya decodificados con sus keys requeridas.
void esperarSobreV1(Map<String, Object?> sobre) {
  expect(sobre.keys.toSet(), {'guardadoISO', 'especialidades', 'consultorios'});
  expect(sobre['guardadoISO'], isA<String>());
  expect(
    DateTime.tryParse(sobre['guardadoISO']! as String),
    isNotNull,
    reason: 'guardadoISO debe ser una fecha ISO parseable',
  );

  final especialidades = sobre['especialidades']! as List<Object?>;
  for (final item in especialidades) {
    final mapa = mapaDe(item);
    expect(mapa.keys.toSet(), {'id', 'nombre', 'requierePase'});
    expect(mapa['id'], isA<num>());
    expect(mapa['nombre'], isA<String>());
    expect(mapa['requierePase'], isA<bool>());
  }

  final consultorios = sobre['consultorios']! as List<Object?>;
  for (final item in consultorios) {
    final mapa = mapaDe(item);
    expect(mapa.keys.toSet(), {'id', 'nombre'});
    expect(mapa['id'], isA<num>());
    expect(mapa['nombre'], isA<String>());
  }
}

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
// Fixtures de las 5 rutas del repositorio (caso 8).
// ---------------------------------------------------------------------------

Map<String, Object?> consultorioJson(int id, {String? ubicacion}) => {
  'id': id,
  'numero': id,
  'piso': 1,
  'ubicacion': ubicacion,
};

Map<String, Object?> turnoJson(
  int id, {
  String dia = 'MIERCOLES',
  int consultorioId = 3,
  String estado = 'HABILITADO',
}) => {
  'id': id,
  'diaSemana': dia,
  'horaInicio': '09:00:00',
  'horaFin': '12:00:00',
  'medicoId': 17,
  'especialidadId': 4,
  'consultorioId': consultorioId,
  'capacidadMaxima': 12,
  'estado': estado,
  'horasDisponibles': const ['09:00:00', '10:30:00'],
};

final reservaJson = <String, Object?>{
  'id': 74930,
  'pacienteId': 1,
  'medicoId': 17,
  'especialidadId': 4,
  'turnoId': 11,
  'fecha': '2026-11-11',
  'numeroEnTurno': 3,
  'estado': 'RESERVADO',
};

Map<String, Object?> reservaDetalleJson(int id) => {
  'id': id,
  'estado': 'RESERVADO',
  'fecha': '2026-11-11',
  'hora': '10:30:00',
  'numeroEnTurno': 3,
  'turnoId': 11,
  'medico': {'id': 17, 'nombre': 'Médico 17', 'apellido': 'Apellido 17'},
  'especialidad': {
    'id': 4,
    'nombre': 'Especialidad 4',
    'descripcion': 'Descripción 4',
    'requierePase': false,
  },
  'consultorio': {'id': 3, 'numero': 3, 'piso': 1, 'ubicacion': 'PB'},
  'pase': {'id': 900, 'fechaVencimiento': '2026-12-31'},
};

TurnoReservable turnoDeAgenda() => TurnoReservable(
  id: 11,
  medicoId: 17,
  especialidadId: 4,
  consultorioId: 3,
  diaSemana: DiaSemana.LUNES,
  horaInicio: '09:00:00',
  horaFin: '12:00:00',
  estado: EstadoTurno.HABILITADO,
  capacidadMaxima: 12,
);

void main() {
  group('Caso 1 · primera lectura sin caché (MISS)', () {
    test('consulta el origen (1+1), persiste el sobre v1 y devuelve '
        'EXACTAMENTE el catálogo del origen', () async {
      final backend = BackendCatalogo();
      final almacen = AlmacenLocalEnMemoria();
      final repo = decoradorCon(
        backend.cliente,
        almacen: almacen,
        ahora: () => ahoraFija,
      );

      final catalogo = await repo.cargarCatalogo();

      expect(backend.llamadasEspecialidades, 1);
      expect(backend.llamadasConsultorios, 1);
      esperarCatalogo(
        catalogo,
        especialidades: especialidadesBaseEsperadas,
        consultorios: consultoriosBaseEsperados,
      );

      final sobre = await leerSobre(almacen);
      esperarSobreV1(sobre);
      expect(sobre['guardadoISO'], ahoraFija.toIso8601String());
      // El sobre guarda los productos YA decodificados, incluida la
      // presentación «Consultorio N» que genera el HTTP.
      final especialidades = sobre['especialidades']! as List<Object?>;
      expect(mapaDe(especialidades[0])['nombre'], 'Especialidad A');
      expect(mapaDe(especialidades[1])['requierePase'], isTrue);
      final consultorios = sobre['consultorios']! as List<Object?>;
      expect(mapaDe(consultorios[0])['nombre'], 'Consultorio 1');
      expect(mapaDe(consultorios[1])['nombre'], 'Consultorio 2');
    });
  });

  group('Caso 2 · caché FRESCO', () {
    test(
      'edad 0 ≤ ttl: 0 llamadas HTTP y respuesta idéntica al sobre',
      () async {
        final backend = BackendCatalogo();
        final almacen = AlmacenLocalEnMemoria();
        await almacen.escribir(claveCache, sobreViejoJson);
        final repo = decoradorCon(
          backend.cliente,
          almacen: almacen,
          ahora: () => ahoraFija,
        );

        final catalogo = await repo.cargarCatalogo();

        expect(
          backend.llamadasEspecialidades,
          0,
          reason: 'un cache fresco no consulta el origen',
        );
        expect(backend.llamadasConsultorios, 0);
        esperarCatalogo(
          catalogo,
          especialidades: especialidadesViejasEsperadas,
          consultorios: consultoriosViejosEsperados,
        );
        expect(
          await almacen.leer(claveCache),
          sobreViejoJson,
          reason: 'un cache fresco no se reescribe',
        );
      },
    );
  });

  group('Caso 3 · caché STALE (stale-while-revalidate, D4)', () {
    test('sirve el cache YA y dispara EXACTAMENTE UNA ola de revalidación '
        'que actualiza el sobre con los datos del origen', () async {
      final backend = BackendCatalogo();
      final almacen = AlmacenLocalEnMemoria();
      await almacen.escribir(claveCache, sobreViejoJson);
      final nuevaHora = ahoraFija.add(const Duration(hours: 25));
      final repo = decoradorCon(
        backend.cliente,
        almacen: almacen,
        ahora: () => nuevaHora,
      );

      final catalogo = await repo.cargarCatalogo();

      // La respuesta sale del sobre viejo (independiente de la ola de fondo).
      esperarCatalogo(
        catalogo,
        especialidades: especialidadesViejasEsperadas,
        consultorios: consultoriosViejosEsperados,
      );

      await pumpEventQueue();

      expect(
        backend.llamadasEspecialidades,
        1,
        reason: 'exactamente UNA ola de refresco',
      );
      expect(backend.llamadasConsultorios, 1);

      final sobre = await leerSobre(almacen);
      esperarSobreV1(sobre);
      final guardado = DateTime.parse(sobre['guardadoISO']! as String);
      expect(
        guardado.isBefore(nuevaHora),
        isFalse,
        reason: 'guardadoISO debe ser ≥ el instante del refresco',
      );
      // Rehidratado = datos DEL ORIGEN de esa ola, no los viejos del sobre.
      final especialidades = sobre['especialidades']! as List<Object?>;
      expect(mapaDe(especialidades[0])['nombre'], 'Especialidad A');
      expect(mapaDe(especialidades[1])['nombre'], 'Especialidad B');
      final consultorios = sobre['consultorios']! as List<Object?>;
      expect(mapaDe(consultorios[0])['nombre'], 'Consultorio 1');
      expect(mapaDe(consultorios[1])['nombre'], 'Consultorio 2');
    });
  });

  group('Caso 4 · caché STALE + origen caído durante el refresco (D5)', () {
    test('Caso 4a · 500 en el refresco: la llamada completa con el cache y '
        'el fallo SOLO se loggea (sobre intacto)', () async {
      final backend = BackendCatalogo()..statusErrorEspecialidades = 500;
      final almacen = AlmacenLocalEnMemoria();
      await almacen.escribir(claveCache, sobreViejoJson);
      final nuevaHora = ahoraFija.add(const Duration(hours: 25));

      final logs = <String>[];
      final debugPrintOriginal = debugPrint;
      debugPrint = (String? mensaje, {int? wrapWidth}) {
        if (mensaje != null) logs.add(mensaje);
      };
      addTearDown(() {
        debugPrint = debugPrintOriginal;
      });

      final repo = decoradorCon(
        backend.cliente,
        almacen: almacen,
        ahora: () => nuevaHora,
      );

      final catalogo = await repo.cargarCatalogo();

      // No lanza: la respuesta ya fue servida desde el cache stale.
      esperarCatalogo(
        catalogo,
        especialidades: especialidadesViejasEsperadas,
        consultorios: consultoriosViejosEsperados,
      );

      await pumpEventQueue();

      expect(
        logs.any((linea) => linea.contains('refresco del catálogo')),
        isTrue,
        reason: 'el fallo de la tarea de fondo SOLO se loggea',
      );
      expect(
        await almacen.leer(claveCache),
        sobreViejoJson,
        reason: 'una ola fallida no debe reescribir el sobre',
      );
    });

    test('Caso 4b · conexión que lanza (timeout) en el refresco: la llamada '
        'completa normal y conserva el sobre', () async {
      final backend = BackendCatalogo()..timeoutEspecialidades = true;
      final almacen = AlmacenLocalEnMemoria();
      await almacen.escribir(claveCache, sobreViejoJson);
      final nuevaHora = ahoraFija.add(const Duration(hours: 25));
      final repo = decoradorCon(
        backend.cliente,
        almacen: almacen,
        ahora: () => nuevaHora,
      );

      final catalogo = await repo.cargarCatalogo();

      esperarCatalogo(
        catalogo,
        especialidades: especialidadesViejasEsperadas,
        consultorios: consultoriosViejosEsperados,
      );

      await pumpEventQueue();

      expect(
        backend.llamadasEspecialidades,
        1,
        reason: 'la ola intentó el origen y falló en la primera ruta',
      );
      expect(
        backend.llamadasConsultorios,
        1,
        reason: 'especialidades y consultorios se piden a la vez',
      );
      expect(
        await almacen.leer(claveCache),
        sobreViejoJson,
        reason: 'el cache vigente se conserva ante el fallo del refresco',
      );
    });
  });

  group('Caso 5 · sin caché + origen ServerError (RNF-09)', () {
    test('500 en /api/especialidades: propaga ErrorServidor tal cual y NO '
        'escribe nada', () async {
      final backend = BackendCatalogo()..statusErrorEspecialidades = 500;
      final almacen = AlmacenLocalEnMemoria();
      final repo = decoradorCon(
        backend.cliente,
        almacen: almacen,
        ahora: () => ahoraFija,
      );

      final error = await falloEsperado(
        () => repo.cargarCatalogo(),
        ErrorServidor,
      );

      expect(error.status, 500);
      expect(
        error.mensajeDeBackend,
        'Ocurrió un problema del servidor interno.',
      );
      expect(
        await almacen.leer(claveCache),
        isNull,
        reason: 'una lectura fallida no inventa un sobre',
      );
      expect(backend.llamadasEspecialidades, 1);
      expect(
        backend.llamadasConsultorios,
        1,
        reason: 'especialidades y consultorios se piden a la vez',
      );
    });
  });

  group('Caso 6 · caché CORRUPTO: borrar + delegar + repersistir (D8)', () {
    test(
      'Caso 6a · JSON roto (FormatException) → sobre válido repersistido',
      () async {
        final backend = BackendCatalogo();
        final almacen = AlmacenLocalEnMemoria();
        await almacen.escribir(claveCache, '{"no es json');
        final repo = decoradorCon(
          backend.cliente,
          almacen: almacen,
          ahora: () => ahoraFija,
        );

        final catalogo = await repo.cargarCatalogo();

        esperarCatalogo(
          catalogo,
          especialidades: especialidadesBaseEsperadas,
          consultorios: consultoriosBaseEsperados,
        );
        expect(backend.llamadasEspecialidades, 1);
        expect(backend.llamadasConsultorios, 1);

        final sobre = await leerSobre(almacen);
        esperarSobreV1(sobre);
        expect(sobre['guardadoISO'], ahoraFija.toIso8601String());
      },
    );

    // Cada entrada es un sobre JSON VÁLIDO pero con shape inválido (D8:
    // validación estricta, sin defaults inventados). Todos deben tratarse
    // como MISS, borrarse y repersistirse desde el origen.
    final shapesInvalidos = <String, String>{
      'guardadoISO no parseable': jsonEncode({
        'guardadoISO': 'no-es-fecha',
        'especialidades': <Map<String, Object?>>[],
        'consultorios': <Map<String, Object?>>[],
      }),
      'especialidad sin requierePase': jsonEncode({
        'guardadoISO': ahoraFija.toIso8601String(),
        'especialidades': [
          {'id': 1, 'nombre': 'Especialidad A'},
        ],
        'consultorios': catalogoConsultoriosBase,
      }),
      'lista de consultorios ausente': jsonEncode({
        'guardadoISO': ahoraFija.toIso8601String(),
        'especialidades': catalogoEspecialidadesBase,
      }),
      'raíz que no es un mapa': jsonEncode(['no', 'es', 'un', 'sobre']),
    };

    for (final entrada in shapesInvalidos.entries) {
      test('Caso 6b · shape inválido (${entrada.key}) → borra, delega y '
          'repersiste', () async {
        final backend = BackendCatalogo();
        final almacen = AlmacenLocalEnMemoria();
        await almacen.escribir(claveCache, entrada.value);
        final repo = decoradorCon(
          backend.cliente,
          almacen: almacen,
          ahora: () => ahoraFija,
        );

        final catalogo = await repo.cargarCatalogo();

        esperarCatalogo(
          catalogo,
          especialidades: especialidadesBaseEsperadas,
          consultorios: consultoriosBaseEsperados,
        );
        expect(backend.llamadasEspecialidades, 1);
        expect(backend.llamadasConsultorios, 1);

        final sobre = await leerSobre(almacen);
        esperarSobreV1(sobre);
        expect(sobre['guardadoISO'], ahoraFija.toIso8601String());
      });
    }
  });

  group('Caso 7 · forma del sobre y TTL con reloj inyectable', () {
    test('Caso 7a · clave literal y shape v1 exacto: round-trip inverso total '
        'contra el catálogo del origen', () async {
      final backend = BackendCatalogo();
      final almacen = AlmacenLocalEnMemoria();
      final repo = decoradorCon(
        backend.cliente,
        almacen: almacen,
        ahora: () => ahoraFija,
      );

      final catalogo = await repo.cargarCatalogo();
      final sobre = await leerSobre(almacen);

      esperarSobreV1(sobre);
      expect(sobre['guardadoISO'], ahoraFija.toIso8601String());

      // Relectura desde el almacén con el reloj congelado: FRESCA (0 HTTP
      // extra) y rehidrata EXACTAMENTE el catálogo persistido.
      final repoRelectura = decoradorCon(
        backend.cliente,
        almacen: almacen,
        ahora: () => ahoraFija,
      );
      final releido = await repoRelectura.cargarCatalogo();

      expect(
        backend.llamadasEspecialidades,
        1,
        reason: 'la relectura no debe tocar el origen',
      );
      expect(backend.llamadasConsultorios, 1);
      esperarCatalogo(
        catalogo,
        especialidades: especialidadesBaseEsperadas,
        consultorios: consultoriosBaseEsperados,
      );
      esperarCatalogo(
        releido,
        especialidades: especialidadesBaseEsperadas,
        consultorios: consultoriosBaseEsperados,
      );
    });

    test(
      'Caso 7b · edad == ttl es FRESCO (límite inclusivo): 0 llamadas',
      () async {
        final backend = BackendCatalogo();
        final almacen = AlmacenLocalEnMemoria();
        await almacen.escribir(claveCache, sobreViejoJson);
        final justoEnElLimite = ahoraFija.add(const Duration(hours: 24));
        final repo = decoradorCon(
          backend.cliente,
          almacen: almacen,
          ahora: () => justoEnElLimite,
        );

        final catalogo = await repo.cargarCatalogo();

        expect(backend.llamadasEspecialidades, 0);
        expect(backend.llamadasConsultorios, 0);
        esperarCatalogo(
          catalogo,
          especialidades: especialidadesViejasEsperadas,
          consultorios: consultoriosViejosEsperados,
        );
      },
    );

    test(
      'Caso 7c · edad == ttl + 1 ms es STALE: 1 ola tras pumpEventQueue',
      () async {
        final backend = BackendCatalogo();
        final almacen = AlmacenLocalEnMemoria();
        await almacen.escribir(claveCache, sobreViejoJson);
        final apenasPasado = ahoraFija.add(
          const Duration(hours: 24, milliseconds: 1),
        );
        final repo = decoradorCon(
          backend.cliente,
          almacen: almacen,
          ahora: () => apenasPasado,
        );

        final catalogo = await repo.cargarCatalogo();

        esperarCatalogo(
          catalogo,
          especialidades: especialidadesViejasEsperadas,
          consultorios: consultoriosViejosEsperados,
        );

        await pumpEventQueue();

        expect(backend.llamadasEspecialidades, 1);
        expect(backend.llamadasConsultorios, 1);
        final sobre = await leerSobre(almacen);
        expect(DateTime.parse(sobre['guardadoISO']! as String), apenasPasado);
      },
    );

    test('Caso 7d · TTL chico explícito (1 min) con reloj +2 min → STALE '
        '(manda el reloj inyectado, no el del sistema)', () async {
      final backend = BackendCatalogo();
      final almacen = AlmacenLocalEnMemoria();
      await almacen.escribir(claveCache, sobreViejoJson);
      final dosMinutos = ahoraFija.add(const Duration(minutes: 2));
      final repo = decoradorCon(
        backend.cliente,
        almacen: almacen,
        ttl: const Duration(minutes: 1),
        ahora: () => dosMinutos,
      );

      final catalogo = await repo.cargarCatalogo();

      esperarCatalogo(
        catalogo,
        especialidades: especialidadesViejasEsperadas,
        consultorios: consultoriosViejosEsperados,
      );

      await pumpEventQueue();

      expect(backend.llamadasEspecialidades, 1);
      expect(backend.llamadasConsultorios, 1);
    });
  });

  group('Caso 8 · el resto de métodos delega 1:1 SIN tocar persistencia (D2)', () {
    test(
      'Caso 8a · listarTurnosHabilitados/confirmarReserva/'
      'datosDelPaciente/obtenerReservasPaciente delegan y no escriben caché',
      () async {
        final almacen = AlmacenLocalEnMemoria();
        var llamadasConsultorios = 0;
        var llamadasTurnos = 0;
        var llamadasReservasGet = 0;
        var llamadasTotales = 0;
        http.Request? peticionPostReserva;
        http.Request? peticionGetReservas;

        final cliente = MockClient((peticion) async {
          llamadasTotales++;
          if (peticion.method == 'POST' &&
              peticion.url.path == '/api/reservas') {
            peticionPostReserva = peticion;
            return respuesta(201, reservaJson);
          }
          if (peticion.url.path == '/api/consultorios') {
            llamadasConsultorios++;
            return respuesta(200, pagina([consultorioJson(3)]));
          }
          if (peticion.url.path == '/api/turnos/habilitados') {
            llamadasTurnos++;
            // E1: el server ya filtra los HABILITADO.
            return respuesta(200, pagina([turnoJson(11, estado: 'HABILITADO')]));
          }
          if (peticion.url.path == '/api/usuarios/perfil') {
            return respuesta(200, {
              'nombre': 'Ana',
              'apellido': 'Pérez',
              'email': 'ana@example.uy',
              'cedula': '12345678',
            });
          }
          if (peticion.url.path == '/api/reservas') {
            llamadasReservasGet++;
            peticionGetReservas = peticion;
            return respuesta(200, pagina([reservaDetalleJson(74921)]));
          }
          throw StateError(
            'Ruta inesperada: ${peticion.method} ${peticion.url}',
          );
        });

        final repo = decoradorCon(
          cliente,
          almacen: almacen,
          ahora: () => ahoraFija,
        );

        // 1) listarTurnosHabilitados: un solo listado E1 (sin consultorios).
        final turnos = await repo.listarTurnosHabilitados();
        expect(turnos, hasLength(1));
        final turno = turnos.single;
        expect(turno.id, 11);
        expect(turno.medicoId, 17);
        expect(turno.especialidadId, 4);
        expect(turno.consultorioId, 3);
        expect(turno.diaSemana, DiaSemana.MIERCOLES);
        expect(turno.horaInicio, '09:00:00');
        expect(turno.horaFin, '12:00:00');
        expect(turno.capacidadMaxima, 12);
        expect(turno.estado, EstadoTurno.HABILITADO);
        // Sin nombres inventados: el TurnoDTO viaja solo con ids.
        expect(turno.nombreMedico, isNull);
        expect(turno.nombreEspecialidad, isNull);
        expect(turno.nombreConsultorio, isNull);
        expect(llamadasConsultorios, 0);
        expect(llamadasTurnos, 1);
        expect(await almacen.leer(claveCache), isNull);

        // 2) confirmarReserva: POST con body EXACTO y parseo del 201.
        final reserva = await repo.confirmarReserva(
          turnoId: 11,
          fecha: DateTime(2026, 11, 11),
          hora: '09:00:00',
        );
        final post = peticionPostReserva!;
        expect(post.method, 'POST');
        expect(post.url.toString(), '$urlBase/api/reservas');
        expect(jsonDecode(post.body), {
          'turnoId': 11,
          'fecha': '2026-11-11',
          'hora': '09:00:00',
        });
        expect(reserva.id, 74930);
        expect(reserva.turnoId, 11);
        expect(reserva.fecha, DateTime(2026, 11, 11));
        expect(reserva.numeroEnTurno, 3);
        expect(reserva.estado, EstadoReserva.RESERVADO);
        expect(await almacen.leer(claveCache), isNull);

        // 3) datosDelPaciente: delega al perfil (1 llamada), sin escrituras.
        final llamadasAntesDeDatos = llamadasTotales;
        final datos = await repo.datosDelPaciente();
        expect(datos?.cedula, '12345678');
        expect(llamadasTotales, llamadasAntesDeDatos + 1);
        expect(await almacen.leer(claveCache), isNull);

        // 4) obtenerReservasPaciente: delega; el id NO viaja como query.
        final reservas = await repo.obtenerReservasPaciente('x');
        final get = peticionGetReservas!;
        expect(get.method, 'GET');
        expect(get.url.path, '/api/reservas');
        expect(get.url.queryParameters.containsKey('pacienteId'), isFalse);
        expect(get.url.queryParameters.containsKey('id'), isFalse);
        expect(get.url.queryParameters, {'pagina': '0', 'tamano': '100'});
        expect(llamadasReservasGet, 1);
        expect(reservas, hasLength(1));
        final detalle = reservas.single;
        expect(detalle.id, 74921);
        expect(detalle.turnoId, 11);
        expect(detalle.numeroEnTurno, 3);
        expect(detalle.estado, EstadoReserva.RESERVADO);
        expect(detalle.fecha, DateTime(2026, 11, 11, 10, 30));

        // NINGUNO de los métodos delegados escribió el cache.
        expect(
          await almacen.leer(claveCache),
          isNull,
          reason: 'los datos vivos (turnos/historial) no se cachean (D2)',
        );
      },
    );

    test('Caso 8b · horariosDeTurno delega 1:1 (una sola lectura de agenda '
        'E2) sin tocar persistencia', () async {
      final almacen = AlmacenLocalEnMemoria();
      var llamadasTurnos = 0;
      final cliente = MockClient((peticion) async {
        if (peticion.url.path == '/api/turnos/agenda') {
          llamadasTurnos++;
          return respuesta(200, [
            {
              'turnoId': 11,
              'dias': [
                for (final fecha in const [
                  '2026-10-26',
                  '2026-11-02',
                  '2026-11-09',
                  '2026-11-16',
                ])
                  {
                    'fecha': fecha,
                    'horasDisponibles': ['09:00:00', '10:30:00'],
                  },
              ],
            },
          ]);
        }
        throw StateError('Ruta inesperada: ${peticion.method} ${peticion.url}');
      });
      final repo = decoradorCon(
        cliente,
        almacen: almacen,
        ahora: () => ahoraFija,
      );

      final dias = await repo.horariosDeTurno(turnoDeAgenda());

      // Lunes 26/10/2026 + horizonte de 28 días → 4 lunes, en UNA lectura.
      expect(llamadasTurnos, 1);
      expect(dias, hasLength(4));
      expect(dias.first.fecha, DateTime(2026, 10, 26));
      expect(dias.last.fecha, DateTime(2026, 11, 16));
      final grupo = dias.first.grupos.single;
      expect(grupo.consultorioId, 3);
      expect(grupo.consultorio, isNull);
      expect(grupo.horarios.map((h) => h.hora).toList(), ['09:00', '10:30']);
      expect(grupo.horarios.map((h) => h.numero).toList(), [1, 2]);
      expect(dias.first.total, 2);
      expect(
        await almacen.leer(claveCache),
        isNull,
        reason: 'la agenda viva NUNCA se cachea (D2)',
      );
    });
  });
}
