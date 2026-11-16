// Implementación HTTP de `ConsultasRepo` (Historia Clínica, RF-12/RF-13/
// RF-35 — plan Móvil 7 §2.3, plantilla F6 = `reserva_repo_http.dart`).
//
// Único responsable de convertir JSON → modelos de `domain/models/` (los
// mapeos `desdeConsultaResumenDto`/`desdeConsultaDetalleDto` de M1 ya
// esperan el shape camelCase de los records Java); el transporte vive SOLO
// en [ApiClient] y los errores `ApiError` propagan tal cual (NUNCA se
// atrapan ni se reempaquetan — RNF-09): `401/403 → ErrorSesion`,
// `404 → ErrorNoEncontrado`, `5xx → ErrorServidor`, timeout/socket →
// `ErrorConexion`.
//
// RN-08: `pacienteId` NO viaja en query en NINGÚN método — el backend
// resuelve al paciente por token de la sesión; el parámetro queda solo
// por la firma congelada del repo (alimenta al modo demo/mock).
//
// Paginación: `pagina/tamano` (divergencia española congelada, igual que
// `/api/reservas`): drenaje con `tamano=100` + guard de página vacía,
// repicado LOCAL del patrón de reservas (replicación sin extraer helper
// cross-repo — nota M2 del plan).
import '../../domain/models/consulta_clinica.dart';
import '../../domain/models/catalogos.dart';
import '../../domain/models/filtro_historia_clinica.dart';
import '../services/api_client.dart';
import 'consultas_repo.dart';
import 'especialidad_repo.dart';

class ConsultasRepoHttp implements ConsultasRepo {
  // El reloj inyectable de la plantilla de reservas NO viaja acá: este
  // repo no tiene nada que comparar contra «hoy» (RF-12/13 viajan LocalDate
  // del backend; RF-35 no fecha compara) — se agrega el día que lo precise
  // (cero campos muertos, misma regla de la casa).
  ConsultasRepoHttp(this._api);

  final ApiClient _api;

  /// `tamano` máximo del drenaje (divergencia congelada: NO más de 100 —
  /// misma de reservas; el backend pagina el resultado estable y cada
  /// repetición del ciclo re-manda `pagina/tamano`).
  static const _tamano = 100;

  /// Bandera de la alerta «nueva consulta» (§5.3): a nivel de INSTANCIA
  /// (paridad con el modo demo del mock: una vez POR MONTADO de la
  /// pantalla — sin persistencia, deuda §8.3). Solo se marca cuando se
  /// ENTREGÓ un mensaje (revisión M2): un drenaje vacío deja la pregunta
  /// pendiente — una segunda lectura puede encontrar avisos nuevos
  /// registrados entre medio (paridad con el mock, que NO entrega mensaje
  /// si no se sabe de avisos).
  bool _notificacionEntregada = false;

  @override
  Future<List<ConsultaClinica>> obtenerConsultasPaciente(
    String pacienteId, {
    int? especialidadId,
    DateTime? desde,
    DateTime? hasta,
    OrdenConsultasHistoria orden = OrdenConsultasHistoria.descendente,
  }) async {
    // RF-12 — GET /api/historia-clinica/mia: el listado completo del
    // PACIENTE AUTENTICADO, drenando TODAS las páginas con `tamano=100`
    // (el backend pagina el resultado estable; `pagina` avanza 0,1,2…
    // hasta agotar `totalElementos`, y una página vacía corta el ciclo).
    // Los filtros y el orden se aplican en el backend antes de paginar. Sin
    // catch: los `ApiError` propagan tal cual (RNF-09).
    final query = <String, String>{
      if (especialidadId != null) 'especialidadId': '$especialidadId',
      if (desde != null) 'desde': _fechaIso(desde),
      if (hasta != null) 'hasta': _fechaIso(hasta),
      'orden': orden.transporte,
    };
    final paginas = await _todasLasPaginas(
      '/api/historia-clinica/mia',
      query: query,
    );
    return List.unmodifiable([
      for (final json in paginas) ConsultaClinica.desdeConsultaResumenDto(json),
    ]);
  }

  @override
  Future<List<Especialidad>> listarEspecialidades() =>
      EspecialidadRepositoryHttp(_api).listar();

  @override
  Future<ConsultaClinica> detalleConsulta(String consultaId) async {
    // RF-13 — GET /api/consultas/{id}: el detalle clínico completo con el
    // id codificado seguro en el path (el parámetro llega String de la UI
    // y si es parseable-num viaja tal cual). Sin catch: los `ApiError` del
    // transporte (404 de ajena/inexistente incluido) propagan tal cual.
    final respuesta = await _api.get(
      '/api/consultas/${Uri.encodeComponent(consultaId)}',
    );
    return ConsultaClinica.desdeConsultaDetalleDto(respuesta);
  }

  @override
  Future<String?> marcarNotificacionLeida(String pacienteId) async {
    // RF-35 — GET /api/notificaciones (§5.3): drena TODAS las páginas y
    // devuelve el `mensaje` de la MÁS RECIENTE (el backend ya ordena DESC —
    // el primero de la página 0); sin notificaciones → null. En HTTP NO
    // existe endpoint de marcar-leída: la bandera vive en la INSTANCIA
    // del repo (§5.3).
    //
    // Bandera de instancia (semántica del mock: una vez por montado): la
    // 2ª llamada NO vuelve a tocar el repo — responde null sin consulta.
    // Si la 1ª FALLA (ApiError) el throw escapa ANTES de la asignación:
    // la bandera NO se marca — el reintento de la UI re-consulta al vivo.
    // Y (revisión M2) SOLO se marca cuando se entregó un MENSAJE: con el
    // drenaje VACÍO la pregunta queda abierta (la próxima lectura puede
    // traer avisos nuevos registrados entre medio — paridad del mock).
    if (_notificacionEntregada) return Future.value(null);
    final paginas = await _todasLasPaginas('/api/notificaciones');
    final mensaje = paginas.isEmpty ? null : paginas.first['mensaje'];
    final texto = mensaje?.toString();
    final entregable = texto == null || texto.trim().isEmpty ? null : texto;
    if (entregable != null) _notificacionEntregada = true;
    return entregable;
  }

  // ---------------------------------------------------------------------------
  // Paginación (patrón de la plantilla, REPICADO local — nota M2 del plan):
  // `PagedResponse` con lista en `contenido` y cardinal en `totalElementos`.
  // ---------------------------------------------------------------------------
  Future<List<Map<String, Object?>>> _todasLasPaginas(
    String ruta, {
    Map<String, String> query = const {},
  }) async {
    final acumuladas = <Map<String, Object?>>[];
    var pagina = 0;
    var totalElementos = 0;
    do {
      final respuesta = await _api.get(
        ruta,
        query: {...query, 'pagina': '$pagina', 'tamano': '$_tamano'},
      );
      final contenido = _contenidoDe(respuesta);
      acumuladas.addAll(contenido);
      // Guard defensivo (F6): un `totalElementos` mentiroso no congela el
      // drenaje — una página vacía corta acá.
      if (contenido.isEmpty) break;
      totalElementos = respuesta['totalElementos'] is num
          ? (respuesta['totalElementos'] as num).toInt()
          : acumuladas.length;
      pagina++;
    } while (acumuladas.length < totalElementos);
    return acumuladas;
  }

  static String _fechaIso(DateTime fecha) =>
      '${fecha.year.toString().padLeft(4, '0')}-'
      '${fecha.month.toString().padLeft(2, '0')}-'
      '${fecha.day.toString().padLeft(2, '0')}';

  /// Clave `contenido` del `PagedResponse` (ficha F1/F7).
  static List<Map<String, Object?>> _contenidoDe(Map<String, Object?> pagina) {
    final contenido = pagina['contenido'];
    if (contenido is! List) return const [];
    return contenido.whereType<Map<String, Object?>>().toList(growable: false);
  }
}
