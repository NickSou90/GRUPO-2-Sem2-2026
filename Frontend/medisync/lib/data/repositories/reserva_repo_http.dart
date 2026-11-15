// Implementación HTTP de `ReservaRepo` (CU 2.2, fase lógica — plan §7).
//
// Único responsable de convertir JSON → modelos de `domain/models/`; el
// transporte vive SOLO en [ApiClient] y los errores `ApiError` propagan tal
// cual (nunca se atrapan ni se reempaquetan): la UI hace `on ApiError catch`
// y muestra `mensajeDeBackend` (RNF-09). El repo NO replica reglas de
// negocio del backend (corte RN-06, cupos con estado ≠ CANCELADO, pases,
// duplicados): los 409/404 del POST son el árbitro final; su única regla
// propia es la de presentación «ocultar horas ya pasadas de hoy» (§7.3).
//
// Convenciones de query (divergencia congelada con P3/P4 — respétalas, NO
// unificar): los catálogos usan Spring Pageable (`page/size/sort`) y
// `GET /api/turnos` usa `pagina/tamano/orden` (`tamano` ≤ 100). Ambos
// responden `PagedResponse` (lista en `contenido`, cardinal en
// `totalElementos`): la decodificación es propia de este repo (patrón F5).
import '../../domain/models/catalogo_reserva.dart';
import '../../domain/models/disponibilidad.dart';
import '../../domain/models/filtro_historial.dart';
import '../../domain/models/reserva.dart';
import '../../domain/models/turno.dart'; // DiaSemana — enums del contrato
import '../../domain/models/url_foto.dart';
import '../services/api_client.dart';
import 'reserva_repo.dart';

class ReservaRepoHttp implements ReservaRepo {
  ReservaRepoHttp(this._api, {DateTime Function()? ahora})
      : _ahora = ahora ?? DateTime.now;

  final ApiClient _api;

  /// Reloj inyectable (imprescindible para los tests de «horas de hoy ya
  /// pasadas» con MockClient); default es el reloj del sistema.
  final DateTime Function() _ahora;

  /// `tamano`/`size` máximos de la API (divergencia congelada: NO más de 100).
  static const _tamano = 100;

  static const _horizonteDias = 28; // plan §6.2: 4 semanas

  @override
  Future<CatalogoReserva> cargarCatalogo() async {
    // 7.1 — ambos son Spring Pageable: `?page=0&size=100&sort=id` (literal;
    // la convención `pagina/tamano/orden` es SOLO de /api/turnos). No hay
    // precheck de pase: el veredicto lo da el 409 del POST.
    final especialidades = await _todasLasPaginas(
      '/api/especialidades',
      clavePagina: 'page',
      claveTamano: 'size',
      queryExtra: const {'sort': 'id'},
    );
    final consultorios = await _todasLasPaginas(
      '/api/consultorios',
      clavePagina: 'page',
      claveTamano: 'size',
      queryExtra: const {'sort': 'id'},
    );
    // Dedup defensiva por id (§7.1) SIN romper el orden estable de llegada.
    final especialidadesUnicas = <int, ReferenciaEspecialidad>{};
    for (final json in especialidades) {
      final especialidad = _especialidadDe(json);
      especialidadesUnicas.putIfAbsent(especialidad.id, () => especialidad);
    }
    final consultoriosUnicos = <int, ReferenciaConsultorio>{};
    for (final json in consultorios) {
      final consultorio = _consultorioDe(json);
      consultoriosUnicos.putIfAbsent(consultorio.id, () => consultorio);
    }
    return CatalogoReserva(
      especialidades: List.unmodifiable(especialidadesUnicas.values),
      consultorios: List.unmodifiable(consultoriosUnicos.values),
    );
  }

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() async {
    // 7.2 — método AUTOCONTENIDO: consulta los consultorios por su cuenta
    // (sin encadenarse a cargarCatalogo, sin cache entre métodos). Los
    // métodos de este repo siguen sin compartir estado; el costo FIJO del
    // catálogo (especialidades+consultorios) lo absorbe ahora el decorator
    // `ReservaRepoConCacheCatalogo` que la fábrica `crearReservaRepo` pone
    // sobre este repo (plan-movil-7 D1); turnos/ocupación siguen SIN
    // cachearse: dato vivo del CU (tabla §1.3 del plan-movil-7).
    final consultorios = await _todasLasPaginas(
      '/api/consultorios',
      clavePagina: 'page',
      claveTamano: 'size',
      queryExtra: const {'sort': 'id'},
    );
    final habilitados = <TurnoReservable>[];
    for (final json in consultorios) {
      final consultorioId = _intDe(json['id']);
      if (consultorioId == null) continue;
      // Query EXACTA por consultorio (§7.2.2): `consultorioId` es OBLIGATORIO
      // (400 `DatosInvalidosException` si falta) y la paginación va con
      // `pagina/tamano/orden`. Si `totalElementos > 100`, se itera
      // `pagina=1, 2, …` hasta agotar (no se asume que 100 alcanza).
      final turnos = await _todasLasPaginas(
        '/api/turnos',
        clavePagina: 'pagina',
        claveTamano: 'tamano',
        queryExtra: {'consultorioId': '$consultorioId', 'orden': 'id,asc'},
      );
      // Filtro SOLO de presentación (§7.2.3): solo los HABILITADO, mapeados
      // a `TurnoReservable` con los IDs del DTO, SIN inventar nombres (la UI
      // muestra «Médico #<id>» y/o el nombre del catálogo cuando exista).
      // Un consultorio fallando (500/404/401...) PROPAGA el `ApiError`
      // completo: no se consume el resto silenciando (§7.2.4).
      for (final turno in turnos) {
        if (turno['estado'] == 'HABILITADO') {
          habilitados.add(_turnoReservableDe(turno));
        }
      }
    }
    return List.unmodifiable(habilitados);
  }

  @override
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno) async {
    // 7.3 — el backend ya calcula la agenda fina (cupos por estado ≠
    // CANCELADO, corte RN-06, suspensiones) vía `horasDisponibles` del
    // `TurnoDTO` consultado con `?fecha=` (D-3): el repo USA `horasDisponibles`
    // tal cual llega y aplica SOLO la regla de presentación de hoy.
    final ahora = _ahora();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);

    final dias = <DiaDisponible>[];
    for (var i = 0; i < _horizonteDias; i++) {
      final fecha = hoy.add(Duration(days: i));
      if (fecha.weekday != _diaDe(turno.diaSemana)) continue;

      final respuesta = await _api.get('/api/turnos', query: {
        'consultorioId': '${turno.consultorioId}',
        'fecha': _fechaTransporte(fecha),
        'pagina': '0',
        'tamano': '$_tamano',
        'orden': 'id,asc',
      });
      final turnoDelDia = _turnoDelDia(respuesta, turno.id);
      // No aparece (suspensión/agotado/shape parcial) o `horasDisponibles`
      // NULL/vacía → fecha sin horarios (D-4): muere sin erigir tarjeta.
      final horas = turnoDelDia?['horasDisponibles'];
      if (horas is! List || horas.isEmpty) continue;

      final enFechaDeHoy = fecha.isAtSameMomentAs(hoy);
      // Presentación: si f == hoy, quitar las horas ≤ 'ahora' (el corte fino
      // de 15 min ya lo aplicó el backend — §7.3 paso 4).
      final horasPresentables = <String>[];
      for (final horaJson in horas) {
        final horaCompleta = '$horaJson'; // 'HH:mm:ss' — SI el backend
        // devolviese slots con segundos ≠ 00, se congela con P4 (§6.3).
        if (enFechaDeHoy && !_esFutura(horaCompleta, ahora)) continue;
        horasPresentables.add(horaCompleta);
      }
      // Orden estable por hora antes de numerar (solo presentacional).
      horasPresentables.sort((a, b) => _horaCorta(a).compareTo(_horaCorta(b)));
      // Mapeo a `HorarioDisponible`: hora 'HH:mm' (sin segundos) y `numero`
      // = índice+1 dentro de la fecha — ⚠ el `numero` del HTTP NO es el
      // numeroEnTurno final del POST: es solo la posición del chip en la
      // presentación (§7.3 paso 5).
      final horarios = <HorarioDisponible>[
        for (var indice = 0; indice < horasPresentables.length; indice++)
          HorarioDisponible(
            turnoId: turno.id,
            fecha: fecha,
            hora: _horaCorta(horasPresentables[indice]),
            numero: indice + 1,
          ),
      ];
      if (horarios.isEmpty) continue; // Sin chips: la fecha no se lista.
      // Grupo de consultorio ÚNICO por llamada (§7.3 paso 6). El nombre
      // queda null: cada llamada es independiente y ACÁ no se cachea nada
      // por método (el catálogo de reserva lo cachea el decorator de la
      // fábrica — plan-movil-7; turnos/ocupación siguen sin cachear: dato
      // vivo, tabla §1.3 del plan). La UI resuelve el nombre con el
      // catálogo que ya cargó, o cae a «Consultorio <id>».
      dias.add(
        DiaDisponible(
          fecha: fecha,
          grupos: [
            GrupoHorarios(
              consultorio: null,
              consultorioId: turno.consultorioId,
              horarios: List.unmodifiable(horarios),
            ),
          ],
          total: horarios.length,
        ),
      );
    }
    // Ya viene ordenada por fecha (el horizonte avanza día a día). Vacía
    // (todas ausentes) == [] — la vista muestra el texto del mock.
    return List.unmodifiable(dias);
  }

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) async {
    // 7.4 — body EXACTO del `ReservaRequest` congelado: {turnoId, fecha
    // 'yyyy-MM-dd', hora 'HH:mm:ss'}. La `hora` llega ya normalizada (viene
    // de `HorarioDisponible.horaTransporte`): el repo NO la re-formatea.
    // NINGÚN catch: 400→ErrorDatosInvalidos, 401→ErrorSesion,
    // 404→ErrorNoEncontrado, 409→ErrorConflicto, 5xx→ErrorServidor,
    // timeout/sin conexión→ErrorConexion — la VM los maneja como ya lo hace.
    final respuesta = await _api.post(
      '/api/reservas',
      cuerpo: {
        'turnoId': turnoId,
        'fecha': _fechaTransporte(fecha),
        'hora': hora,
      },
    );
    return Reserva.fromJson(respuesta); // el 201 es el `ReservaDTO` directo
  }

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() {
    // 7.5 — el bloque de datos se mantiene OCULTO (cero llamadas HTTP). La
    // sesión real del CU 1.1 ya habita (Sesion trae nombreCompleto/correo),
    // PERO `DatosPacienteReserva` exige `cedula` (obligatoria, no-nullable) y
    // la sesión NO la trae: alimentar nombre/correo parcial impondría
    // INVENTAR la cédula (regla 1 de AGENTS.md — jamás). El día que el
    // backend la sume a `SesionDTO` (etapa de sesión real D-FE4), acá se
    // compone el `DatosPacienteReserva` desde la sesión.
    return Future.value(null);
  }

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) async {
    // RF-10 — GET /api/reservas: historial del PACIENTE AUTENTICADO — NO
    // manda `pacienteId`: la sesión lo resuelve (RN-08); el parámetro queda
    // solo para el modo demo/mock del portal móvil (misma firma unificada
    // §2.1 del plan Móvil 4). Paginado en español del endpoint
    // (`pagina/tamano`, divergencia congelada ya replicada en
    // `_todasLasPaginas`): se agotan TODAS las páginas. Sin filtros ni
    // `orden`: el default del backend (recientes primero) es el que
    // reproducen próximas/pasadas de la presentación (por fecha+estado).
    // Sin catch: los `ApiError` (401/403 del PACIENTE/FUNCIONARIO, 5xx,
    // conexión) propagan tal cual (RNF-09).
    final paginas = await _todasLasPaginas(
      '/api/reservas',
      clavePagina: 'pagina',
      claveTamano: 'tamano',
    );
    return List.unmodifiable([
      for (final json in paginas) _reservaDetalleDe(json),
    ]);
  }

  @override
  Future<List<Reserva>> historialReservasPaciente(
    String pacienteId, {
    FiltroHistorialReservas? filtros,
  }) async {
    // RF-10 con búsqueda: mismo GET /api/reservas, ahora CON los filtros del
    // §5.1 en `queryExtra`. `pacienteId` NO viaja (RN-08: la sesión resuelve
    // al paciente — el parámetro de la firma solo alimenta al mock). Cada
    // página del drenaje REPITE todos los filtros: el backend pagina el
    // resultado YA filtrado; `tamano`=100 y el guard de página vacía son los
    // de [_todasLasPaginas] sin cambios. Sin catch: los `ApiError` (400
    // «El orden debe ser ASC o DESC.», 401/403 de sesión, 5xx, conexión)
    // propagan tal cual (RNF-09) — jamás se reempaquetan.
    final paginas = await _todasLasPaginas(
      '/api/reservas',
      clavePagina: 'pagina',
      claveTamano: 'tamano',
      queryExtra: _queryDe(filtros),
    );
    return List.unmodifiable([
      for (final json in paginas) _reservaDetalleDe(json),
    ]);
  }

  /// RF-09 — cancelación: `DELETE /api/reservas/{id}` (204 sin cuerpo) con
  /// header `Authorization` del token de sesión (lo agrega [ApiClient]).
  @override
  Future<void> cancelarReserva(
    String pacienteId, {
    required int reservaId,
  }) async {
    // 204 sin cuerpo — el backend es el árbitro (RN-05/RN-13);
    // los 409/404/403 salen como `ApiError` de `ApiClient` tal cual.
    await _api.delete('/api/reservas/$reservaId');
  }

  /// Query de los filtros RF-10 (§5.1): `especialidadId` (del MÉDICO de la
  /// reserva) solo cuando viene — si el id no existe el backend filtra y
  /// responde vacío (no hay 400 dedicado); `desde`/`hasta` como parte-date
  /// ISO `yyyy-MM-dd` (LocalDate INCLUSIVO sobre la FECHA de la reserva) y
  /// `orden` SIEMPRE UPPERCASE ('ASC'/'DESC') cuando viene — el parámetro
  /// OMITIDO deja el default del backend («recientes primero», DESC).
  /// `pagina`/`tamano` NO van acá: los agrega [_todasLasPaginas] para el
  /// drenaje. Solo alimenta al historial — [obtenerReservasPaciente]
  /// sigue congelado SIN filtros.
  static Map<String, String> _queryDe(FiltroHistorialReservas? filtros) {
    if (filtros == null) return const {};
    return {
      if (filtros.especialidadId != null)
        'especialidadId': '${filtros.especialidadId}',
      if (filtros.desde != null) 'desde': _fechaTransporte(filtros.desde!),
      if (filtros.hasta != null) 'hasta': _fechaTransporte(filtros.hasta!),
      if (filtros.orden != null) 'orden': filtros.orden!.transporte,
    };
  }

  /// `ReservaDetalleDTO` (RF-10) decodificado al shape `Reserva` (D-5).
  /// El detalle trae `medico{id, nombre, apellido, urlFoto}` y
  /// `especialidad/consultorio`. Del médico viajan al dominio su nombre y
  /// su foto (para mostrarlos con la reserva); especialidad y consultorio
  /// los resuelve la presentación por contexto (turnos/catálogo), igual que
  /// en la cascada de creación. Los ids faltantes quedan null (sin
  /// inventar).
  ///
  /// FECHA+HORA (M1.2, igual que el mock `reserva_repo_mock.dart
  /// `obtenerReservasPaciente`): el `ReservaDetalleDTO` viaja con `fecha`
  /// (LocalDate `yyyy-MM-dd`) y `hora` (LocalTime `HH:mm:ss`) SEPARADOS, y
  /// este repo los compone en el `DateTime` único del `Reserva` (parseo de
  /// la fecha + horas/minutos de la hora): así demo y HTTP emiten el MISMO
  /// shape y la presentación móvil formatea «…, 10:30 h» con la franja real
  /// también (el modelo `Reserva` no lleva campo de hora — P4).
  Reserva _reservaDetalleDe(Map<String, Object?> json) {
    final medico = json['medico'];
    final especialidad = json['especialidad'];
    final idMedico = medico is Map<String, Object?> ? _intDe(medico['id']) : null;
    final idEspecialidad = especialidad is Map<String, Object?>
        ? _intDe(especialidad['id'])
        : null;
    final nombreMedico = medico is Map<String, Object?>
        ? [medico['nombre'], medico['apellido']]
              .whereType<String>()
              .where((parte) => parte.trim().isNotEmpty)
              .join(' ')
        : '';
    return Reserva(
      id: _intDe(json['id'])!,
      turnoId: _intDe(json['turnoId'])!,
      fecha: _fechaConHoraDe(json['fecha']! as String, json['hora']),
      numeroEnTurno: _intDe(json['numeroEnTurno'])!,
      estado: EstadoReserva.desdeJson(json['estado']! as String),
      medicoId: idMedico,
      especialidadId: idEspecialidad,
      nombreMedico: nombreMedico.isEmpty ? null : nombreMedico,
      urlFotoMedico: medico is Map<String, Object?>
          ? urlFotoDe(medico['urlFoto'])
          : null,
    );
  }

  /// Composición `fecha` + `hora` del `ReservaDetalleDTO` (doc de
  /// [_reservaDetalleDe]). Parseo ROBUSTO del transporte de la hora:
  /// esperamos `HH:mm:ss` (LocalTime JSR-310 en JSON), pero tolera
  /// `HH:mm` (sin segundos → 0). Hora ausente/malformada (shape parcial)
  /// degrada a la medianoche de la fecha — no rompe el histórico.
  static DateTime _fechaConHoraDe(String fecha, Object? hora) {
    final franja = DateTime.parse(fecha); // LocalDate → medianoche local
    final textoHora = hora is String ? hora.trim() : '';
    if (textoHora.isEmpty) return franja;
    final partes = textoHora.split(':');
    final horas = int.tryParse(partes.first) ?? 0;
    final minutos = partes.length > 1 ? int.tryParse(partes[1]) ?? 0 : 0;
    final segundos = partes.length > 2 ? int.tryParse(partes[2]) ?? 0 : 0;
    return franja.add(Duration(hours: horas, minutes: minutos, seconds: segundos));
  }

  // ---------------------------------------------------------------------------
  // Paginación y decodificación propia (patrón F5; `paged_response.dart` de F1
  // sigue sin mergearse — TODO: migrar al genérico cuando publique).
  // ---------------------------------------------------------------------------

  /// Trae TODAS las páginas de `ruta` hasta agotar `totalElementos` (§7.2.2:
  /// `tamano`/`size` máxima = [_tamano] y luego pagina+1, +2, …). La
  /// convención de claves de query la elige el llamador: `page/size` para los
  /// catálogos (con `sort`), `pagina/tamano` para /api/turnos (con `orden`).
  /// Si la respuesta NO trae `totalElementos` (shape parcial en discusión con
  /// P4 — ver test del fixture), se trata como una sola página completa.
  Future<List<Map<String, Object?>>> _todasLasPaginas(
    String ruta, {
    required String clavePagina,
    required String claveTamano,
    Map<String, String> queryExtra = const {},
  }) async {
    final acumuladas = <Map<String, Object?>>[];
    var pagina = 0;
    var totalElementos = 0;
    do {
      final respuesta = await _api.get(ruta, query: {
        ...queryExtra,
        clavePagina: '$pagina',
        claveTamano: '$_tamano',
      });
      final contenido = _contenidoDe(respuesta);
      acumuladas.addAll(contenido);
      // Guard defensivo: si un `totalElementos` mentiroso quedara en páginas
      // vacías el bucle no termina nunca — una página vacía corta acá.
      if (contenido.isEmpty) break;
      totalElementos = _intDe(respuesta['totalElementos']) ?? acumuladas.length;
      pagina++;
    } while (acumuladas.length < totalElementos);
    return acumuladas;
  }

  /// Clave `contenido` del `PagedResponse` (decodificación propia, patrón F5).
  static List<Map<String, Object?>> _contenidoDe(Map<String, Object?> pagina) {
    final contenido = pagina['contenido'];
    if (contenido is! List) return const [];
    return contenido.whereType<Map<String, Object?>>().toList(growable: false);
  }

  /// El `TurnoDTO` con id pedido dentro de la página (puede no venir).
  static Map<String, Object?>? _turnoDelDia(
    Map<String, Object?> respuesta,
    int turnoId,
  ) {
    for (final turno in _contenidoDe(respuesta)) {
      if (_intDe(turno['id']) == turnoId) return turno;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Mapeadores JSON → modelos de dominio (TurnoDTO → TurnoReservable con los
  // IDs del DTO; SIN extender el `turno.dart` de CU 4.1 que no parsea
  // `horasDisponibles` — acoplamiento prohibido por el plan §2).
  // ---------------------------------------------------------------------------

  ReferenciaEspecialidad _especialidadDe(Map<String, Object?> json) =>
      ReferenciaEspecialidad(
        id: _intDe(json['id'])!,
        nombre: json['nombre']! as String,
        requierePase: json['requierePase'] as bool? ?? false,
      );

  ReferenciaConsultorio _consultorioDe(Map<String, Object?> json) {
    final id = _intDe(json['id'])!;
    final numero = _intDe(json['numero']);
    final ubicacion = json['ubicacion'] as String?;
    // Nombre de presentación (misma convención del formulario-alta CU 4.1):
    // la ubicación cuando existe; si no, «Consultorio N» con el numero.
    final nombre = (ubicacion == null || ubicacion.trim().isEmpty)
        ? 'Consultorio ${numero ?? id}'
        : ubicacion;
    return ReferenciaConsultorio(id: id, nombre: nombre);
  }

  TurnoReservable _turnoReservableDe(Map<String, Object?> json) =>
      TurnoReservable(
        id: _intDe(json['id'])!,
        medicoId: _intDe(json['medicoId'])!,
        especialidadId: _intDe(json['especialidadId'])!,
        consultorioId: _intDe(json['consultorioId'])!,
        diaSemana: DiaSemana.desdeJson(json['diaSemana']! as String),
        horaInicio: json['horaInicio']! as String, // 'HH:mm:ss' (transporte)
        horaFin: json['horaFin']! as String,
        estado: EstadoTurno.HABILITADO, // ya filtrado por el llamador
        capacidadMaxima: _intDe(json['capacidadMaxima']),
        // El listado por consultorio trae nombre y foto del médico; los
        // demás nombres siguen resolviéndose por ID (plan §7.2.3).
        nombreMedico: switch (json['nombreMedico']) {
          final String nombre when nombre.trim().isNotEmpty => nombre,
          _ => null,
        },
        urlFotoMedico: urlFotoDe(json['urlFotoMedico']),
      );

  // ---------------------------------------------------------------------------
  // Helpers de transporte
  // ---------------------------------------------------------------------------

  /// LocalDate `yyyy-MM-dd` de la fecha del dominio.
  static String _fechaTransporte(DateTime fecha) {
    final mm = fecha.month.toString().padLeft(2, '0');
    final dd = fecha.day.toString().padLeft(2, '0');
    return '${fecha.year.toString().padLeft(4, '0')}-$mm-$dd';
  }

  /// `HorarioDisponible.hora` es 'HH:mm' — sin segundos (§7.3 paso 5).
  static String _horaCorta(String horaTransporte) =>
      horaTransporte.split(':').take(2).join(':');

  /// Regla de presentación de hoy: ¿la hora (del día) es posterior a `ahora`?
  /// Compara segundos crudos: 'HH:mm:ss' del transporte contra el instante.
  static bool _esFutura(String horaTransporte, DateTime ahora) {
    final partes = horaTransporte.split(':');
    final h = int.parse(partes[0]);
    final m = partes.length > 1 ? int.parse(partes[1]) : 0;
    final s = partes.length > 2 ? int.parse(partes[2]) : 0;
    final segundosHora = h * 3600 + m * 60 + s;
    final segundosAhora =
        ahora.hour * 3600 + ahora.minute * 60 + ahora.second;
    return segundosHora > segundosAhora; // ≤ ahora se OCULTA (§7.3 paso 4)
  }

  static int? _intDe(Object? valor) =>
      valor == null ? null : (valor as num).toInt();

  /// Dart weekday: LUNES=1 … DOMINGO=7 — coincide con DiaSemana.index + 1.
  static int _diaDe(DiaSemana dia) => dia.index + 1;
}
