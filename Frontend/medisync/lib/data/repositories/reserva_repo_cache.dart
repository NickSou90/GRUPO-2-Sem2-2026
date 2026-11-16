// Decorator del plan-movil-7 (D1): `ReservaRepoConCacheCatalogo implements
// ReservaRepo` envuelve al repo HTTP SOLO dentro de la fábrica
// (`crearReservaRepo` — punto único de wiring); pantallas/VMs siguen viendo
// la interfaz `ReservaRepo` congelada D-5 y NINGÚN archivo de `ui/` cambia
// (entregable M2). Alternativa descartada (D1): cachear dentro de
// `ReservaRepoHttp` — choca con su disciplina autocontenida y toca 500+
// tests verdes.
//
// Estrategia (D4): stale-while-revalidate + TTL 24 h. Clave versionada
// `medisync.cache.catalogo_reserva.v1` — el `v1` es el mecanismo de escape
// si el shape del sobre cambiara (subir a v2 re-hidrata de la fuente). El
// caché es global por instalación (D9: el catálogo no tiene PII ni cota por
// rol). Un catálogo stale es aceptable por contrato (D6): el front NO hace
// precheck de `requierePase` (el 409 del POST es el árbitro) y los nombres
// del ticket/portal son presentación.
//
// Errores ASIMÉTRICOS (D5): sin cache el `ApiError` del origen propagara tal
// cual (RNF-09 intacto); con cache (aunque stale) la llamada ya fue servida
// y el fallo del refresco de fondo SOLO se loggea (`_revalidar` — única
// excepción de silencio permitida, documentada y acotada).
//
// Serialización (D7): los mapas JSON ida/vuelta de los modelos
// `Referencia*` viven EN ESTE ARCHIVO (en la capa de datos, por convención
// del repo) — NO en `domain/models/catalogo_reserva.dart`: agregar `toJson`
// al modelo reabriría el archivo migrado «byte a byte». En el sobre se
// guardan los productos YA DECODIFICADOS para que la ida y vuelta sean
// inversas exactas.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../domain/models/catalogo_reserva.dart';
import '../../domain/models/disponibilidad.dart';
import '../../domain/models/filtro_historial.dart';
import '../../domain/models/reserva.dart';
import '../services/api_error.dart';
import 'almacen_local.dart';
import 'reserva_repo.dart';

/// Decorator que cachea EXCLUSIVAMENTE `cargarCatalogo()` (D2 — tabla §1.3:
/// el catálogo es dato casi estático; la ocupación viva de turnos del CU
/// NUNCA se cachea). El resto de los métodos delega 1:1 sin tocar
/// persistencia.
class ReservaRepoConCacheCatalogo implements ReservaRepo {
  /// Constructor LAZY: jamás toca el [almacen] al construir (solo al invocar
  /// [cargarCatalogo]) — crear el repo en tests sin el backend del plugin es
  /// seguro. [ahora] es el reloj inyectable, patrón ya usado por
  /// `ReservaRepoHttp`.
  ReservaRepoConCacheCatalogo({
    required this._origen,
    required this._almacen,
    this.ttl = const Duration(hours: 24),
    DateTime Function()? ahora,
  }) : _ahora = ahora ?? DateTime.now;

  /// Repo real decorado (HTTP en la fábrica); las llamadas de MISS y los
  /// refrescos de fondo lo consultan.
  final ReservaRepo _origen;

  /// Persistencia del sobre (D3); inyectable para tests (fake en memoria).
  final AlmacenLocal _almacen;

  /// Edad máxima del cache para considerarlo FRESCO (D4); vencido → STALE.
  final Duration ttl;

  /// Reloj inyectable (imprescindible para los tests de TTL); default es el
  /// reloj del sistema.
  final DateTime Function() _ahora;

  /// Clave VERSIONADA del sobre (D4): el `v1` es el mecanismo de escape si
  /// el shape del sobre cambia. Global por instalación (D9).
  static const _clave = 'medisync.cache.catalogo_reserva.v1';

  @override
  Future<CatalogoReserva> cargarCatalogo() => _cargarCatalogoConCache();

  /// Algoritmo EXACTO del plan-movil-7 §M2:
  ///
  /// 1. leer sobre de `AlmacenLocal` (clave `medisync.cache.catalogo_reserva.v1`);
  /// 2. sobre válido y guardadoISO ≤ ttl (fresco) → devolver cache
  ///    [0 llamadas HTTP];
  /// 3. sobre válido y guardadoISO > ttl (stale) → devolver cache YA y
  ///    revalidar en background [1 llamada HTTP de fondo];
  /// 4. sobre ausente/corrupto → borrar clave si existía, delegar al origen,
  ///    serializar el resultado y persistir [comportamiento de HOY];
  /// 5. (2/3): si el origen falla en el refresco de fondo → conservar cache;
  ///    log; NINGÚN error surfaced fuera de la tarea (D5).
  Future<CatalogoReserva> _cargarCatalogoConCache() async {
    final crudo = await _almacen.leer(_clave); // 1.
    final sobre = crudo == null ? null : _decodificarSobre(crudo);
    if (sobre == null) {
      // 4. MISS (sin cache o JSON corrupto): D8 — borrar la clave si
      // existía (borrar una clave inexistente no lanza) y consultar de
      // verdad.
      if (crudo != null) await _almacen.borrar(_clave);
      return _desdeElOrigen();
    }
    final guardado = _guardadoDe(sobre);
    final catalogo = _catalogoDe(sobre);
    if (guardado == null || catalogo == null) {
      // 4. Shape inválido (D8) = validación ESTRICTA del sobre: se borra y
      // se consulta — un cache que no parsea como el shape vigente NO se
      // arregla con fallbacks.
      await _almacen.borrar(_clave);
      return _desdeElOrigen();
    }
    // 2. Edad del cache contra el TTL con el reloj inyectable.
    final edad = _ahora().difference(guardado);
    if (edad <= ttl) return catalogo; // FRESCO: 0 llamadas HTTP.
    // 3. STALE (D4): se sirve YA (sin spinner) y el refresco corre en
    // fondo; su fallo jamás envenena la llamada ya servida (D5).
    unawaited(_revalidar());
    return catalogo;
  }

  /// 5 de §M2 — revalidación de fondo del stale-while-revalidate (D4):
  /// consulta al origen y persiste el sobre fresco.
  ///
  /// ÚNICA excepción permitida al RNF-09 (D5): corre en FONDO DESPUÉS de
  /// servir el cache — la llamada ya fue servida con datos stale, así que
  /// ningún error debe salir de la tarea (el llamador ya recibió su
  /// respuesta y no hay camino de UI que lo escuche). Solo se loggea con
  /// `debugPrint` (no `print`: lint `avoid_print` del repo) y se CONSERVA el
  /// cache vigente. Acotado a DOS errores: `ApiError` (todo el catálogo de
  /// errores del backend/conexión, tal como los clasifica el `ApiClient`) y
  /// `FormatException` (una respuesta corrupta). Cualquier OTRO tipo de
  /// error NO se atrapa — propaga en la tarea de fondo tal cual.
  Future<void> _revalidar() async {
    try {
      final fresco = await _origen.cargarCatalogo();
      await _almacen.escribir(_clave, jsonEncode(_sobreDe(fresco, _ahora())));
    } on ApiError catch (e) {
      debugPrint(
        'ReservaRepoConCacheCatalogo: el refresco del catálogo en el fondo '
        'falló; se conserva el cache ($e)',
      );
    } on FormatException catch (e) {
      debugPrint(
        'ReservaRepoConCacheCatalogo: el refresco del catálogo en el fondo '
        'falló; se conserva el cache ($e)',
      );
    }
  }

  /// Camino de MISS (4 de §M2): delega al origen SIN catch (RNF-09: el
  /// `ApiError` del origen propaga tal cual — caso 5 del plan §M3), luego
  /// serializa el resultado con el reloj actual y persiste el sobre; el
  /// catálogo devuelto es el 1:1 del origen (caso 1 del plan §M3).
  Future<CatalogoReserva> _desdeElOrigen() async {
    final catalogo = await _origen.cargarCatalogo();
    await _almacen.escribir(_clave, jsonEncode(_sobreDe(catalogo, _ahora())));
    return catalogo;
  }

  // ---------------------------------------------------------------------------
  // Resto de métodos: delegación directa 1:1 (D2) — sin catch y SIN tocar
  // persistencia: ocupación viva NUNCA se cachea (tabla §1.3 del plan).
  // ---------------------------------------------------------------------------

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() =>
      _origen.listarTurnosHabilitados();

  @override
  Future<Map<int, List<DiaDisponible>>> agendasDeTurnos(
    List<TurnoReservable> turnos, {
    DateTime? desde,
    DateTime? hasta,
  }) => _origen.agendasDeTurnos(turnos, desde: desde, hasta: hasta);

  @override
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno) =>
      _origen.horariosDeTurno(turno);

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) =>
      _origen.confirmarReserva(
        turnoId: turnoId,
        fecha: fecha,
        hora: hora,
      );

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      _origen.datosDelPaciente();

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) =>
      _origen.obtenerReservasPaciente(pacienteId);

  @override
  Future<List<Reserva>> historialReservasPaciente(
    String pacienteId, {
    FiltroHistorialReservas? filtros,
  }) =>
      _origen.historialReservasPaciente(pacienteId, filtros: filtros);

  /// RF-09: paso transparente (D2/JAMÁS toca persistencia — este decorator
  /// SOLO cachea el catálogo; la cancelación golpea al origen tal cual y
  /// el `ApiError` propaga sin atraparse, RNF-09).
  @override
  Future<void> cancelarReserva(
    String pacienteId, {
    required int reservaId,
  }) =>
      _origen.cancelarReserva(pacienteId, reservaId: reservaId);

  // ---------------------------------------------------------------------------
  // Serialización del sobre (D7): mapas JSON ida/vuelta de los DECODIFICADOS.
  // En la deserialización NO se inventa defaults: si un dato falta o viene
  // mal tipeado el shape es INVÁLIDO (D8). Las claves EXTRA del sobre NO
  // invalidan (tolerancia de JSON igual que el resto del repo).
  // ---------------------------------------------------------------------------

  /// Sobre v1 (D4) con la marca de tiempo de [guardado] (ISO 8601 del reloj
  /// inyectable) y los productos ya decodificados:
  /// `{guardadoISO, especialidades: [{id, nombre, requierePase}],
  /// consultorios: [{id, nombre}]}`.
  Map<String, Object?> _sobreDe(CatalogoReserva catalogo, DateTime guardado) => {
        'guardadoISO': guardado.toIso8601String(),
        'especialidades': [
          for (final especialidad in catalogo.especialidades)
            {
              'id': especialidad.id,
              'nombre': especialidad.nombre,
              'requierePase': especialidad.requierePase,
            },
        ],
        'consultorios': [
          for (final consultorio in catalogo.consultorios)
            {
              'id': consultorio.id,
              'nombre': consultorio.nombre,
            },
        ],
      };

  /// Decodifica el string crudo del caché a su `Map` sobre; `null` si el
  /// JSON NO parsea [FormatException] o si es JSON válido que NO es el mapa
  /// del sobre (shape inválido de entrada — mismo trato que MISS).
  Map<String, Object?>? _decodificarSobre(String crudo) {
    final Object? decodificado;
    try {
      decodificado = jsonDecode(crudo);
    } on FormatException {
      return null;
    }
    if (decodificado is! Map<String, Object?>) return null;
    return decodificado;
  }

  /// `guardadoISO` del sobre: debe ser String PARSEABLE (D8 estricto — un
  /// timestamp ausente/malformado invalida el sobre completo); `null` si no.
  DateTime? _guardadoDe(Map<String, Object?> sobre) {
    final iso = sobre['guardadoISO'];
    if (iso is! String) return null;
    return DateTime.tryParse(iso);
  }

  /// Lista v1 de especialidades del sobre: Mapas con `id` num, `nombre`
  /// String NO vacío y `requierePase` bool (D8: sin defaults inventados —
  /// un elemento incompleto invalida la lista y con ella el sobre).
  /// `null` si la lista está ausente o mal tipeada.
  List<ReferenciaEspecialidad>? _especialidadesDe(Object? valor) {
    if (valor is! List) return null;
    final referencias = <ReferenciaEspecialidad>[];
    for (final item in valor) {
      if (item is! Map) return null;
      final id = item['id'];
      final nombre = item['nombre'];
      final requierePase = item['requierePase'];
      if (id is! num ||
          nombre is! String ||
          nombre.isEmpty ||
          requierePase is! bool) {
        return null;
      }
      referencias.add(
        ReferenciaEspecialidad(
          id: id.toInt(),
          nombre: nombre,
          requierePase: requierePase,
        ),
      );
    }
    return List.unmodifiable(referencias);
  }

  /// Lista v1 de consultorios del sobre: Mapas con `id` num y `nombre`
  /// String NO vacío (el nombre viaja YA decodificado: `ubicacion` si no
  /// vacía, sino «Consultorio N» — decodificación vigente del HTTP); `null`
  /// si la lista está ausente o mal tipeada.
  List<ReferenciaConsultorio>? _consultoriosDe(Object? valor) {
    if (valor is! List) return null;
    final referencias = <ReferenciaConsultorio>[];
    for (final item in valor) {
      if (item is! Map) return null;
      final id = item['id'];
      final nombre = item['nombre'];
      if (id is! num || nombre is! String || nombre.isEmpty) return null;
      referencias.add(
        ReferenciaConsultorio(id: id.toInt(), nombre: nombre),
      );
    }
    return List.unmodifiable(referencias);
  }

  /// Reconstruye el `CatalogoReserva` del sobre v1; `null` cuando el shape
  /// es inválido (cualquier campo requerido ausente o mal tipeado — D8).
  /// Las listas van inmutables al reconstruir (igual que las que devuelve
  /// el HTTP).
  CatalogoReserva? _catalogoDe(Map<String, Object?> sobre) {
    final especialidades = _especialidadesDe(sobre['especialidades']);
    final consultorios = _consultoriosDe(sobre['consultorios']);
    if (especialidades == null || consultorios == null) return null;
    return CatalogoReserva(
      especialidades: especialidades,
      consultorios: consultorios,
    );
  }
}
