import 'package:flutter/foundation.dart';

import '../../../../data/repositories/consultas_repo.dart';
import '../../../../data/repositories/crear_consultas_repo.dart';
import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../data/services/api_error.dart';
import '../../../../domain/models/catalogos.dart';
import '../../../../domain/models/consulta_clinica.dart';
import '../../../../domain/models/filtro_historia_clinica.dart';

/// Estado del ViewModel de la Historia Clínica móvil (RF-12/RF-13, plan
/// móvil 3 §5): máquina de estados `cargando / listo / error(banner)` PLUS
/// el detalle-on-demand de RF-13 (plan Móvil 7 §5.4).
///
/// - `ConsultasRepo` por constructor con la FÁBRICA como default — el
///   punto único de composición es `crearConsultasRepo()` (HTTP por
///   default, `MEDISYNC_DEMO=true` mantiene el mock; mismo patrón del
///   ReservaRepo desde el post-swap del plan 5/6). La vista NUNCA
///   instancia el mock: el default vive acá (§2.4 del plan 7).
/// - Consultas: de la más reciente a la más antigua (orden del repo; en
///   HTTP los nombres/especialidad/diagnóstico llegan RESUELTOS del
///   backend — cero contexto turnos/catálogo).
/// - DETALLE-ON-DEMAND (§5.4): el resolvedor `_detalles` cachea la
///   consulta ENRIQUECIDA por id; [cargarDetalles] es idempotente (ya
///   cacheado NO re-consulta) y el fallo del repo queda AISLADO en el
///   mapa [errorDetalle] con `mensajeDeBackend` tal cual (RNF-09) — un
///   error de detalle NO toca la lista ni el banner global.
/// - Notificación de "nueva consulta registrada": al cargar, el VM marca
///   leídas UNA sola vez por sesión/instancia (bandera del repo); el
///   mensaje obtenido alimenta a [AlertaNuevaConsulta].
/// - Paciente: id demo (`pacienteDemoId`) como en el plan móvil 0; la
///   sesión real (CU 1.1) lo pasa por constructor.
/// - [error]: banner con reintentar que se muestra ENCIMA del contenido
///   — NO reemplaza la lista (contrato de la vista, revisión del plan 3).
class HistoriaClinicaMovilViewModel extends ChangeNotifier {
  HistoriaClinicaMovilViewModel({
    ConsultasRepo? repositorio,
    this._pacienteId = pacienteDemoId,
  }) : _repositorio = repositorio ?? crearConsultasRepo();

  final ConsultasRepo _repositorio;
  final String _pacienteId;

  bool _cargando = true;
  List<ConsultaClinica> _consultas = const [];
  List<Especialidad> _especialidades = const [];
  int? _especialidadIdFiltro;
  DateTime? _desdeFiltro;
  DateTime? _hastaFiltro;
  OrdenConsultasHistoria _orden = OrdenConsultasHistoria.descendente;
  String? _mensajeAlerta;
  String? _error;
  bool _disposed = false;

  // — Detalle-on-demand (§5.4): estado por-id, tres campos coordinados —
  // la lista de arriba NUNCA se toca.
  final Map<String, ConsultaClinica> _detalles = {};
  final Set<String> _cargandoDetalles = {};
  final Map<String, String> _erroresDetalle = {};

  /// true mientras no respondió el repo (mock: casi instantáneo).
  bool get cargando => _cargando;

  /// Consultas realizadas del paciente, más reciente primero. Las
  /// versiones ENRIQUECIDAS (del detalle RF-13) NO van acá: la vista las
  /// toma con [consulta] — el renglón base queda como llegó del repo.
  List<ConsultaClinica> get consultas => List.unmodifiable(_consultas);
  List<Especialidad> get especialidades => List.unmodifiable(_especialidades);
  int? get especialidadIdFiltro => _especialidadIdFiltro;
  DateTime? get desdeFiltro => _desdeFiltro;
  DateTime? get hastaFiltro => _hastaFiltro;
  OrdenConsultasHistoria get orden => _orden;

  /// La consulta ENRIQUECIDA del id (detalle RF-13 ya cargado) o null
  /// (aún no expandida / aún cargando): la vista resuelve
  /// `vm.consulta(id) ?? consulta` (§5.4) — la tarjeta muestra los campos
  /// reales solo cuando el detalle ya llegó.
  ConsultaClinica? consulta(String id) => _detalles[id];

  /// El detalle del id está en vuelo (indicador chico del tile, §5.4).
  bool cargandoDetalle(String id) => _cargandoDetalles.contains(id);

  /// Mensaje del mini-banner de la tarjeta cuyo detalle FALLÓ
  /// (`mensajeDeBackend` del `ApiError` tal cual — RNF-09; null = ok).
  /// Es POR-SALTAJE: nunca toca [error] global ni la lista.
  String? errorDetalle(String id) => _erroresDetalle[id];

  /// Mensaje de la alerta de "nueva consulta registrada": no null solo en
  /// la primera carga de esta sesión (mock: una vez por instancia).
  String? get mensajeAlerta => _mensajeAlerta;

  /// Mensaje de error del banner (null = estado listo).
  String? get error => _error;

  /// Avisa solo si el VM sigue vivo: la carga puede resolver después de un
  /// dispose() (con repo HTTP el Future puede terminar tarde), igual que
  /// en el ViewModel del portal del plan móvil 0.
  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  /// Carga única del listado + marcado de la notificación leída (una vez).
  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    _notificar();
    try {
      _especialidades = await _repositorio.listarEspecialidades();
    } on ApiError catch (error) {
      _error = error.mensajeDeBackend;
    } on FormatException catch (error) {
      _error = error.message;
    } catch (_) {
      _error =
          'No pudimos cargar las especialidades. Revisa tu conexión e '
          'inténtalo de nuevo.';
    }

    try {
      _consultas = await _consultasFiltradas();
      // Marcado una sola vez: null cuando ya no queda nada sin leer. El
      // mensaje YA capturado se conserva al reintentar (solo se asigna si
      // el campo está vacío): una re-carga no borra la alerta mostrada.
      _mensajeAlerta ??= await _repositorio.marcarNotificacionLeida(
        _pacienteId,
      );
    } catch (_) {
      // Estado error(banner): la lista queda como estaba (con datos de la
      // carga anterior, si hubo). Con el mock nunca ocurre; con HTTP sí.
      _error =
          'No pudimos cargar tus consultas. Revisa tu conexión e '
          'inténtalo de nuevo.';
    }
    _cargando = false;
    _notificar();
  }

  Future<void> actualizarFiltros({
    required int? especialidadId,
    required DateTime? desde,
    required DateTime? hasta,
    required OrdenConsultasHistoria orden,
  }) async {
    _especialidadIdFiltro = especialidadId;
    _desdeFiltro = desde;
    _hastaFiltro = hasta;
    _orden = orden;
    _cargando = true;
    _error = null;
    _notificar();
    try {
      _consultas = await _consultasFiltradas();
    } on ApiError catch (error) {
      _error = error.mensajeDeBackend;
    } on FormatException catch (error) {
      _error = error.message;
    } catch (_) {
      _error =
          'No pudimos buscar tus consultas. Revisa tu conexión e '
          'inténtalo de nuevo.';
    } finally {
      _cargando = false;
      _notificar();
    }
  }

  Future<List<ConsultaClinica>> _consultasFiltradas() =>
      _repositorio.obtenerConsultasPaciente(
        _pacienteId,
        especialidadId: _especialidadIdFiltro,
        desde: _desdeFiltro,
        hasta: _hastaFiltro,
        orden: _orden,
      );

  /// Reintento del banner de error (mismo flujo de carga).
  Future<void> reintentar() => cargar();

  /// Detalle-on-demand (RF-13, §5.4): al expandir la tarjeta consulta el
  /// detalle del id y lo cachea.
  ///
  /// - IDEMPOTENTE: si el detalle DEL id ya está en [consulta], NO
  ///   re-consulta (expandir N veces ⇒ 1 sola llamada — §5.4); si el MISMO
  ///   id ya está EN VUELO, la segunda llamada también se ignora (la
  ///   primera repite TODO el proceso — divergencia guard, misma regla
  ///   que el loader de la sección RF-10 del plan 6).
  /// - Deja limpiar un error previo del id al ARRANCAR (el reintento del
  ///   mini-banner parte del estado limpio); el éxito también confirma
  ///   el error (defensa).
  /// - `on ApiError catch` ⇒ [errorDetalle](id) = `mensajeDeBackend` tal
  ///   cual — AISLADO por tarjeta: jamás reenvolver, jamás tocar el
  ///   [error] global ni la lista de arriba (§5.4).
  /// - `on ArgumentError catch` (shape parcial del detalle RF-13 que ni
  ///   siquiera mapea — revisión M1 del plan Móvil 7): mismo aislamiento
  ///   con el MENSAJE HUMANIZADO FIJO «El detalle de esta consulta no
  ///   llegó bien.» — jamás crasheo ni texto técnico en el tile.
  /// - [cargandoDetalle] baja SIEMPRE (`finally`), con notify de la casa
  ///   (guard `_disposed`).
  Future<void> cargarDetalles(String id) async {
    if (_detalles.containsKey(id) || _cargandoDetalles.contains(id)) return;
    _cargandoDetalles.add(id);
    _erroresDetalle.remove(id);
    _notificar();
    try {
      final detalle = await _repositorio.detalleConsulta(id);
      _detalles[id] = detalle;
      _erroresDetalle.remove(id);
    } on ArgumentError catch (_) {
      // Shape parcial del detalle RF-13 (no mapea — revisión M1 del plan
      // 7): mensaje amable FIJO por tarjeta (jamás crasheo ni texto
      // técnico en el tile, jamás reenvolver) — el aislamiento igual.
      _erroresDetalle[id] = 'El detalle de esta consulta no llegó bien.';
    } on ApiError catch (errorDeApi) {
      _erroresDetalle[id] = errorDeApi.mensajeDeBackend;
    } finally {
      _cargandoDetalles.remove(id);
      _notificar();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
