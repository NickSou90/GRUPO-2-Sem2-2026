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
  Future<DatosFormularioAlta> obtenerDatosFormularioAlta() async {
    // TODO(congelar con P3): la interfaz expone `obtenerDatosFormularioAlta()`
    // (uno-a-uno con `DatosFormularioAltaDTO`) pero P3 no definió aún la ruta
    // REST que lo expone. Mientras tanto, PLAN B armado con los catálogos de
    // P2 — tres llamadas paginadas (D-006, lista en la clave `contenido`):
    //   - GET /api/especialidades (EspecialidadDTO)
    //   - GET /api/consultorios   (ConsultorioDTO)
    //   - GET /api/usuarios       (UsuarioDTO)
    // Los errores HTTP los lanza [ApiClient]; no se traducen aquí.
    // Cuando P3 publique la ruta, se reemplaza por una sola llamada.
    final respuestaEspecialidades = await _api.get('/api/especialidades');
    final respuestaConsultorios = await _api.get('/api/consultorios');
    final respuestaUsuarios = await _api.get('/api/usuarios');

    // En memoria quedate SOLO con los usuarios de perfil médico: la clave
    // `perfil` con valor `MEDICO` (UsuarioDTO del día 0).
    final usuarios = contenidoDe(respuestaUsuarios);
    final medicos = usuarios
        .where((usuario) => usuario['perfil'] == 'MEDICO')
        .toList(growable: false);

    // El mapeo id/texto y los textos de presentación los fija el contrato
    // congelado (`DatosFormularioAlta.fromJson`): ubicación del consultorio
    // o «Consultorio N», y «nombre apellido» del médico con su especialidad.
    return DatosFormularioAlta.fromJson({
      'especialidades': contenidoDe(respuestaEspecialidades),
      'consultorios': contenidoDe(respuestaConsultorios),
      'medicos': medicos,
    });
  }

  /// Extrae la lista de ítems del `PagedResponse` (clave `contenido`;
  /// D-006). En una página vacía el índice de todas las claves es `[]`.
  static List<Map<String, Object?>> contenidoDe(Map<String, Object?> pagina) {
    final contenido = pagina['contenido'];
    if (contenido is! List) return const [];
    return contenido
        .whereType<Map<String, Object?>>()
        .toList(growable: false);
  }

  @override
  Future<Turno> crearTurno({
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
    required int medicoId,
    required int especialidadId,
    required int consultorioId,
    required int capacidadMaxima,
  }) async {
    // POST /api/turnos — body con las claves del record `AltaTurnoRequest`
    // (día 0): `diaSemana` con el nombre EXACTO del enum y las horas como
    // `HH:mm:ss` (`LocalTime`); los `int` viajan directos.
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
        'capacidadMaxima': capacidadMaxima,
      },
    );
    // La respuesta 201 es el objeto `TurnoDTO` directo (sin envolver),
    // con `estado: DISPONIBLE`.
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
  }) async {
    // SIEMPRE envía la `fechaEntradaEnVigor` que mostró el preview
    // (`SuspenderTurnoRequest`); jamás una fecha recalculada por el cliente.
    final respuesta = await _api.post(
      '/api/turnos/$turnoId/suspension/confirmar',
      cuerpo: {
        'turnoId': turnoId,
        'tipo': tipo.name,
        'fechaEnVigorConfirmada': fechaEnVigorConfirmada,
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
    final respuesta = await _api.post('/api/turnos/$turnoId/habilitacion',
        cuerpo: {
          'diaSemana': diaSemana.name,
          'horaInicio': horaInicio,
          'horaFin': horaFin,
        });
    return Turno.fromJson(respuesta);
  }
}
