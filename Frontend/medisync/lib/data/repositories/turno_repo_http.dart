// Implementación HTTP de la interface `TurnoRepo` para CU 4.1/4.2.
//
// Único responsable de convertir JSON → modelos de `domain/models/`; el
// transporte vive solo en [ApiClient] (regla del README del frontend: las
// vistas no hacen HTTP y los ViewModel → Repo → ApiClient).
//
// Reglas:
// - Las rutas se construyen SIEMPRE con el prefijo `/api` que [ApiClient]
//   resuelve contra `--dart-define=API_BASE_URL`; aquí no se hardcodea base.
// - Los errores `ApiError` propagan tal cual (nunca se atrapan ni se
//   traducen): la UI hace `on ApiError catch` y muestra `mensajeDeBackend`.
// - D-006 (cerrada): los listados responden `PagedResponse` con claves en
//   español; este repo decodifica la clave `contenido` por sí mismo (no
//   importa `paged_response.dart`, propiedad de F1 — ver TODOs abajo).

import '../../domain/models/preview_suspension.dart';
import '../../domain/models/turno.dart';
import '../services/api_client.dart';
import 'turno_repo.dart';

class TurnoRepoHttp implements TurnoRepo {
  TurnoRepoHttp(this._api);

  final ApiClient _api;

  @override
  Future<List<Turno>> listarTurnos({
    int? consultorioId,
    int? especialidadId,
    EstadoTurno? estado,
    int? page,
    int? size,
  }) async {
    // Query SOLO con los filtros presentes; `sort` queda para el
    // congelamiento con P3 (ver divergencias del plan CU 4.1 / brief F2).
    final query = <String, String>{
      if (consultorioId != null) 'consultorioId': '$consultorioId',
      if (especialidadId != null) 'especialidadId': '$especialidadId',
      // El estado viaja con el nombre EXACTO del enum backend.
      if (estado != null) 'estado': estado.name,
      if (page != null) 'page': '$page',
      if (size != null) 'size': '$size',
    };
    final respuesta = await _api.get('/api/turnos', query: query);

    // TODO(congelar con P3): `GET /api/turnos` responde `PagedResponse<TurnoDTO>`
    // con la lista en la clave `contenido` (D-006). Mientras el shape exacto
    // (filtros soportados/`sort`) no se congele, el repo es tolerante: si la
    // clave no está o no trae ítems, devuelve lista vacía en vez de fallar;
    // la UI no se adapta aun a un filtro parcial. Cuando F1 publique
    // `paged_response.dart` se podrá migrar al genérico en un PR chico.
    final contenido = respuesta['contenido'];
    if (contenido is! List) {
      return const [];
    }
    return contenido
        .whereType<Map<String, Object?>>()
        .map(Turno.fromJson)
        .toList(growable: false);
  }

  @override
  Future<List<Turno>> listarMisTurnos({
    int? minimoReservas,
    int? maximoReservas,
  }) async {
    const tamanoPagina = 100;
    final turnos = <Turno>[];
    var pagina = 0;
    var totalElementos = 0;

    do {
      final respuesta = await _api.get(
        '/api/turnos/mios',
        query: {
          if (minimoReservas != null) 'minimoReservas': '$minimoReservas',
          if (maximoReservas != null) 'maximoReservas': '$maximoReservas',
          'pagina': '$pagina',
          'tamano': '$tamanoPagina',
          'orden': 'id,asc',
        },
      );
      final contenido = respuesta['contenido'];
      final total = respuesta['totalElementos'];
      final numeroPagina = respuesta['pagina'];

      if (contenido is! List ||
          total is! num ||
          total < 0 ||
          numeroPagina is! num ||
          numeroPagina.toInt() != pagina) {
        throw const FormatException(
          'El servidor devolvió un listado de turnos inválido.',
        );
      }

      totalElementos = total.toInt();
      for (final elemento in contenido) {
        if (elemento is! Map) {
          throw const FormatException(
            'El servidor devolvió un turno inválido.',
          );
        }
        turnos.add(Turno.fromJson(Map<String, Object?>.from(elemento)));
      }

      if (contenido.isEmpty && turnos.length < totalElementos) {
        throw const FormatException(
          'El servidor no pudo completar el listado de turnos.',
        );
      }
      pagina++;
    } while (turnos.length < totalElementos);

    return List.unmodifiable(turnos);
  }

  @override
  Future<List<Turno>> listarTurnosSuspendidosTemporales() async {
    final formulario = await obtenerDatosFormularioAlta();
    final suspendidos = <Turno>[];

    for (final consultorio in formulario.consultorios) {
      var pagina = 0;
      var totalElementos = 0;
      var elementosLeidos = 0;

      do {
        final respuesta = await _api.get(
          '/api/turnos',
          query: {
            'consultorioId': '${consultorio.id}',
            'pagina': '$pagina',
            'tamano': '100',
            'orden': 'id,asc',
          },
        );
        final contenido = respuesta['contenido'];
        final paginaRespuesta = respuesta['pagina'];
        final total = respuesta['totalElementos'];
        if (contenido is! List ||
            paginaRespuesta is! num ||
            paginaRespuesta.toInt() != pagina ||
            total is! num ||
            total < 0) {
          throw const FormatException(
            'El servidor devolvió un listado de turnos inválido.',
          );
        }

        totalElementos = total.toInt();
        if (contenido.isEmpty && elementosLeidos < totalElementos) {
          throw const FormatException(
            'El servidor no pudo completar el listado de turnos.',
          );
        }
        for (final elemento in contenido) {
          if (elemento is! Map) {
            throw const FormatException(
              'El servidor devolvió un turno inválido.',
            );
          }
          final turno = Turno.fromJson(Map<String, Object?>.from(elemento));
          if (turno.estado == EstadoTurno.SUSPENDIDO_TEMPORAL) {
            suspendidos.add(turno);
          }
        }
        elementosLeidos += contenido.length;
        pagina++;
      } while (elementosLeidos < totalElementos);
    }

    suspendidos.sort((a, b) => a.id.compareTo(b.id));
    return List.unmodifiable(suspendidos);
  }

  @override
  Future<List<Turno>> listarTurnosDeConsultorio(int consultorioId) async {
    if (consultorioId <= 0) {
      throw ArgumentError.value(
        consultorioId,
        'consultorioId',
        'Debe ser un identificador positivo.',
      );
    }

    const tamanoPagina = 100;
    final turnos = <Turno>[];
    var pagina = 0;
    var totalElementos = 0;

    do {
      final respuesta = await _api.get(
        '/api/turnos',
        query: {
          'consultorioId': '$consultorioId',
          'pagina': '$pagina',
          'tamano': '$tamanoPagina',
          'orden': 'id,asc',
        },
      );
      final contenido = respuesta['contenido'];
      final paginaRespuesta = respuesta['pagina'];
      final total = respuesta['totalElementos'];

      if (contenido is! List ||
          paginaRespuesta is! num ||
          paginaRespuesta.toInt() != pagina ||
          total is! num ||
          total < 0) {
        throw const FormatException(
          'El servidor devolvió un listado de turnos inválido.',
        );
      }

      totalElementos = total.toInt();
      if (contenido.isEmpty && turnos.length < totalElementos) {
        throw const FormatException(
          'El servidor no pudo completar el listado de turnos.',
        );
      }
      for (final elemento in contenido) {
        if (elemento is! Map) {
          throw const FormatException(
            'El servidor devolvió un turno inválido.',
          );
        }
        turnos.add(Turno.fromJson(Map<String, Object?>.from(elemento)));
      }
      pagina++;
    } while (turnos.length < totalElementos);

    return List.unmodifiable(turnos);
  }

  @override
  Future<DatosFormularioAlta> obtenerDatosFormularioAlta() async {
    // P3 publicó la ruta única (ver TODO más abajo en historial del PLAN B):
    // `GET /api/turnos/formulario-alta` responde `DatosFormularioAltaDTO` con
    // las claves `especialidades`/`consultorios`/`medicos`, exactamente el
    // shape que esperan los tres `fromJson` congelados de `DatosFormularioAlta`.
    final respuesta = await _api.get('/api/turnos/formulario-alta');
    return DatosFormularioAlta.fromJson(respuesta);
  }

  /// Extrae la lista de ítems del `PagedResponse` (clave `contenido`;
  /// D-006). En una página vacía el índice de todas las claves es `[]`.
  static List<Map<String, Object?>> contenidoDe(Map<String, Object?> pagina) {
    final contenido = pagina['contenido'];
    if (contenido is! List) return const [];
    return contenido.whereType<Map<String, Object?>>().toList(growable: false);
  }

  @override
  Future<Turno> crearTurno({
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
    required int medicoId,
    required int especialidadId,
    required int consultorioId,
  }) async {
    // POST /api/turnos — body con las claves del record `AltaTurnoRequest`
    // (día 0): `diaSemana` con el nombre EXACTO del enum y las horas como
    // `HH:mm:ss` (`LocalTime`); los `int` viajan directos.
    // SIN `capacidadMaxima`: el cupo lo calcula el server (D-1).
    // `409` por solapamiento (RN-03) propaga `ErrorConflicto` del ApiClient.
    final respuesta = await _api.post(
      '/api/turnos',
      cuerpo: {
        'diaSemana': diaSemana.name,
        'horaInicio': horaInicio,
        'horaFin': horaFin,
        'medicoId': medicoId,
        'especialidadId': especialidadId,
        'consultorioId': consultorioId,
      },
    );
    // La respuesta 201 es el objeto `TurnoDTO` directo (sin envolver),
    // con `estado: HABILITADO`.
    return Turno.fromJson(respuesta);
  }

  @override
  Future<PreviewSuspension> previsualizarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
  }) async {
    // ATENCIÓN: body JSON ESCALAR (`"TEMPORAL"` / `"PERMANENTE"`, string
    // crudo, no un objeto) — el `post` de [ApiClient] lo soporta.
    final respuesta = await _api.post(
      '/api/turnos/$turnoId/suspension/previsualizar',
      cuerpo: tipo.name,
    );
    return PreviewSuspension.fromJson(respuesta);
  }

  @override
  Future<Turno> confirmarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
    required String fechaEnVigorConfirmada,
    required String huellaReservasConfirmadas,
  }) async {
    // SIEMPRE envía la `fechaEntradaEnVigor` y la `huellaReservasConfirmadas`
    // que mostró el preview (`SuspenderTurnoRequest`: 400 si la huella no
    // coincide); jamás una fecha recalculada por el cliente.
    final respuesta = await _api.post(
      '/api/turnos/$turnoId/suspension/confirmar',
      cuerpo: {
        'turnoId': turnoId,
        'tipo': tipo.name,
        'fechaEnVigorConfirmada': fechaEnVigorConfirmada,
        'huellaReservasConfirmadas': huellaReservasConfirmadas,
      },
    );
    return Turno.fromJson(respuesta);
  }

  @override
  Future<Turno> habilitarTurno({
    required int turnoId,
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
  }) async {
    // POST /api/turnos/{id}/habilitacion con `ModificacionTurnoRequest`;
    // `409` si el cambio de franja entra en conflicto (RN-03).
    final respuesta = await _api.post(
      '/api/turnos/$turnoId/habilitacion',
      cuerpo: {
        'diaSemana': diaSemana.name,
        'horaInicio': horaInicio,
        'horaFin': horaFin,
      },
    );
    return Turno.fromJson(respuesta);
  }
}
