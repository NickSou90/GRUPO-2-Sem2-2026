// Loader/hidratador de la sección «Historial de reservas» de la tab
// Historia (RF-10, plan Móvil 6 §2.3/§5.3): máquina F5 de la casa
// (`esperando / listo / error(banner)+reintentar`) que hidrata de golpe lo
// que el `MisReservasMovilViewModel` de la sección necesita para
// CONSTRUIRSE con semilla — SIN tocar el VM historial (M3 lo monta
// `listo` con este contexto, idéntico armado que la hoja del inicio).
//
// - Secuencia de hidratación = la MISMA del portal (F3,
//   `inicio_paciente_movil_view_model.cargar`): UNA única lectura del
//   historial SIN filtros (`historialReservasPaciente`, el historial
//   COMPLETO) + `cargarCatalogo()` + `listarTurnosHabilitados()` del MISMO
//   repo compartido; la semilla se genera con el helper público M1
//   (`pasadasDelHistorial` — segmentación F4 dedup, sin re-sort).
// - Errores (patrón F5, RNF-09): `on ApiError catch` → [error] toma
//   `mensajeDeBackend` TAL CUAL (el `detail` español del backend, jamás
//   reempaquetar); la lista/semilla previa NUNCA se descarta al fallar
//   (un reintento que falla conserva lo último que se mostró) y
//   [cargando] vuelve a false en `finally`.
// - Guard de disposed como la casa (portal, historia clínica F5, hoja
//   RF-10): una carga que resuelve después del `dispose()` NO notifica.
import 'package:flutter/foundation.dart';

import '../../../../data/repositories/reserva_repo.dart';
import '../../../../data/services/api_error.dart';
import '../../../../domain/models/catalogo_reserva.dart';
import '../../../../domain/models/disponibilidad.dart';
import '../presentacion_reserva.dart';

/// ViewModel del loader de la sección RF-10 de la tab «Historia» (plan
/// Móvil 6 §5.3, contrato F5 congelado).
///
/// Estados: `esperando` (carga inicial) / `listo` ([semillaPasadas]
/// no null) / `error(banner)` + [reintentar]. La lista previa NO se
/// descarta al fallar: `listo` conserva lo último que cargó (la vista
/// decide cómo presentar banner + lista vigente).
class HistorialSeccionMovilViewModel extends ChangeNotifier {
  // El `ignore` apaga `prefer_initializing_formals` A PROPÓSITO: el
  // parámetro llega con el nombre PÚBLICO de la firma §5.3 del plan, los
  // campos son privados de la casa (mismo criterio del VM RF-10).
  HistorialSeccionMovilViewModel({
    required ReservaRepo repositorio,
    required this.pacienteId,
  }) : _repositorio = repositorio; // ignore: prefer_initializing_formals

  final ReservaRepo _repositorio;

  /// Paciente de la lectura (RN-08): `usuarioId` de la sesión real cuando
  /// el shell lo pasa. En HTTP el backend lo IGNORA (el GET /api/reservas
  /// resuelve al paciente autenticado por token) — solo alimenta al
  /// mock/demo, igual que el portal (F3).
  final String pacienteId;

  bool _cargando = false;
  String? _error;
  List<TurnoReservable> _turnos = const [];
  CatalogoReserva? _catalogo;
  List<VistaReserva>? _semillaPasadas;
  bool _disposed = false;

  /// true SOLO mientras vuela la hidratación (carga inicial o reintento
  /// — la única lectura del VM: jamás hay filtros acá).
  bool get cargando => _cargando;

  /// Mensaje del banner de error (`mensajeDeBackend` del `ApiError` tal
  /// cual — RNF-09). null = estado listo.
  String? get error => _error;

  /// Contexto de nombres ya cargado (turnos de la agenda del MISMO repo)
  /// para construir el `MisReservasMovilViewModel` de la sección. Vacío
  /// hasta que la hidratación lo trajo (o si falló: lo último válido).
  List<TurnoReservable> get turnos => List.unmodifiable(_turnos);

  /// Catálogo del MISMO repo (dropdown de especialidad). null ⇒ se
  /// deshabilita el dropdown y los nombres caen a los fallbacks
  /// «`#<id>`» de `VistaReserva` (regla 1 de AGENTS.md). Queda del último
  /// intento que lo trajo (lo hecho no se deshace al fallar un paso
  /// posterior).
  CatalogoReserva? get catalogo => _catalogo;

  /// Semilla RE-SEGMENTADA (F4, helper `pasadasDelHistorial`) del
  /// historial completo: SOLO la porción «pasadas», en el orden del
  /// contrato. null hasta que UNA hidratación completa llega a `listo`;
  /// un fallo posterior NO la descarta (queda la última cargada).
  List<VistaReserva>? get semillaPasadas =>
      _semillaPasadas == null ? null : List.unmodifiable(_semillaPasadas!);

  /// Avisa solo si el VM sigue vivo: la hidratación puede resolver
  /// después de un `dispose()` (con repo HTTP el `Future` termina tarde)
  /// — mismo guard del portal (plan móvil 0), de la historia clínica (F5)
  /// y del VM RF-10 (H1).
  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  /// Carga inicial (`cargar`) y reintento del banner (`reintentar`): la
  /// MISMA hidratación completa (F5, `reintentar() => cargar()` como la
  /// historia clínica). El banner se limpia AL ARRANCAR (si la anterior
  /// falló, el reintento parte del estado limpio y el fallo nuevo lo
  /// vuelve a setear).
  /// Secuencia F3 en UN solo camino: historial ① → catálogo ② → turnos
  /// ③ → semilla. `on ApiError catch` corta en el primer paso que falló
  /// (el reintento repite TODA la secuencia — decidido: generar la
  /// semilla con un historial vacío por error voltearía la vista a
  /// "vacío" en lugar del banner, y escondería el F5) y las lecturas ya
  /// hechas QUEDAN ([turnos]/[catalogo] conservan lo último válido) sin
  /// generar semilla nueva: la anterior, si había, no se descarta.
  /// `cargando=false` corre SIEMPRE (`finally`).
  ///
  /// SOLO se asimila `ApiError` (elección heredada del VM RF-10 del plan
  /// Móvil 5 — `on ApiError catch` de la casa): cualquier OTRA excepción
  /// NO se asimila y ESCAPA de `cargar()`/`reintentar()` tal cual — el
  /// que la llama (la vista) decide qué hacer con ella. Cero
  /// reempaquetados.
  ///
  /// Guard de REENTRADA (revisión plan móvil 6): si ya hay UNA hidratación
  /// en vuelo (`_cargando == true`), la llamada NUEVA se ignora ENTERA
  /// (return temprano SIN notificar y SIN reiniciar estado — ni banner
  /// limpio, ni spinner que pisa la guard del `finally`): la hidratación
  /// en vuelo ya repite TODO el pipeline (historial+catálogo+turnos
  /// +semilla), así que la llamada ignorada no pierde nada. La llamada
  /// POSTERIOR al termina de la vigente SÍ pasa (nueva hidratación
  /// completa — nada cacheado).
  Future<void> cargar() => _hidratar();

  /// Reintento del banner (F5): la misma hidratación completa que
  /// falló (nada cacheado: repite historial+catálogo+turnos). Comparte
  /// con [cargar] el guard de reentrada: mientras vuela la hidratación,
  /// reintentos extra se ignoran enteros.
  Future<void> reintentar() => _hidratar();

  /// Hidratación ÚNICA de la casa ([cargar]/[reintentar]): el guard de
  /// reentrada NO cancela la en vuelo (una hidratación que empieza
  /// siempre termina — `finally` baja el spinner).
  Future<void> _hidratar() async {
    // EN VUELO: llamada ignorada entera (ver guard en el doc de
    // [cargar]) — sin notify, sin limpiar banner, sin reiniciar spinner.
    if (_cargando) return;

    _cargando = true;
    _error = null;
    _notificar();
    try {
      final historial = await _repositorio.historialReservasPaciente(
        pacienteId, // sin filtros: la lectura COMPLETA (único camino §5.1)
      );
      // Contexto de nombres (F3): del MISMO repo, luego del historial.
      _catalogo = await _repositorio.cargarCatalogo();
      _turnos = await _repositorio.listarTurnosHabilitados();
      _semillaPasadas = List.unmodifiable(
        pasadasDelHistorial(
          historial: historial,
          turnos: _turnos,
          catalogo: _catalogo,
        ),
      );
    } on ApiError catch (errorDeApi) {
      // Banner (RNF-09): mensajeDeBackend tal cual. Lo previo queda —
      // semilla/turnos/catálogo del último éxito (o null en el primero).
      _error = errorDeApi.mensajeDeBackend;
    } finally {
      _cargando = false;
      _notificar();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
