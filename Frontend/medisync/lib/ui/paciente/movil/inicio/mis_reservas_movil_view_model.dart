import 'package:flutter/foundation.dart';

import '../../../../data/repositories/crear_reserva_repo.dart';
import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../data/repositories/reserva_repo.dart';
import '../../../../data/services/api_error.dart';
import '../../../../data/services/pedido_anticipado.dart';
import '../../../../domain/models/catalogo_reserva.dart';
import '../../../../domain/models/disponibilidad.dart';
import '../../../../domain/models/filtro_historial.dart';
import '../../../../domain/models/reserva.dart';
import '../presentacion_reserva.dart';

/// ViewModel del listado de reservas del paciente (RF-10, plan Móvil 5 §5.3
/// — solapa «Pasadas» con filtros, y RF-09 recarga de «Próximas»): máquina
/// de estados `sinFiltros (semilla) / cargando / listo / error(banner)` con
/// el patrón F5 de la historia clínica móvil.
///
/// ## Dos modos de arranque (plan móvil 10, decisión 4 de §5)
///
/// - **Semilla (constructor principal, INTACTO)**: lo usan la hoja «Mis
///   reservas» del portal y la sección «Historial de reservas» de Historia
///   Clínica (F10). [semillaPasadas] es lo que el portal YA calculó (M1.4)
///   y [contextoTurnos]/[contextoCatalogo] el contexto de nombres ya
///   cargado: abrir la hoja NO dispara HTTP nuevo (criterio §7.2 del plan).
/// - **Autónomo (`MisReservasMovilViewModel.autonomo`)**: la pestaña
///   «Reservas» (ETA 2) se autoabastece — el constructor NO recibe semillas;
///   `montar()` hace UNA consulta `obtenerReservasPaciente` al repo, trae el
///   contexto de nombres (catálogo + turnos del MISMO repo, como el portal
///   F7) y segmenta F4. Estados iniciales: [cargandoInicial] (true desde el
///   constructor) → `listo` / [errorInicial] (banner + reintentar, patrón
///   F5). El constructor semilla NO entra en ese estado (jamás carga).
///
/// - ÚNICO camino HTTP de filtros: [aplicarFiltros] — con filtros activos
///   (especialidad/fechas/orden) consulta `historialReservasPaciente` con
///   ESOS parámetros; [limpiarFiltros] vuelve a la semilla SIN consulta.
/// - Segmentación EXACTA a F4 (portal, `_segmentar`): del resultado del
///   repo, `pasadas` es todo lo que NO es (RESERVADO y fecha ≥ hoy). Con
///   filtros activos la lista respeta el orden que ENTREGA el repo (sin
///   re-sort: desc default ⇒ «recientes primero» tal como llega) — la
///   segmentación no reordena, solo descarta lo que es «próxima».
/// - Errores (RNF-09, plan §3): `on ApiError catch` y el banner toma
///   `mensajeDeBackend` tal cual (el `detail` español del backend, jamás
///   reempaquetar); la lista previa NO se descarta al fallar y [cargando]
///   vuelve a false en `finally` — banner encima del contenido con
///   [reintentar].
/// - Guard de ÉPOCA contra consultas en vuelo: cada `_consultar`/`montar`
///   captura un token de época ANTES del `await`; al resolver (dato o
///   `ApiError`), el resultado se aplica SOLO si el token sigue vigente —
///   un [aplicarFiltros]/[limpiarFiltros]/[reintentar]/[montar] posterior
///   incrementa el token, y la respuesta vieja se descarta SIN notificar
///   estados fantasma (ni resultado ni banner de una query que el usuario
///   ya abandonó).
/// - Cancelación (RF-09, §6 M2): [cancelarReserva] ejecuta el
///   `DELETE /api/reservas/{id}` con [cancelando] (spinner por fila vía
///   [reservaCancelandoId]) y, CON ÉXITO, recarga las «Próximas» con el
///   corte D2 (`desde = HOY` inclusivo, cual estado que sea — el estado es
///   SOLO badge: la fila futura cancelada queda en Próximas con
///   «Cancelada», igual que la web). El `ApiError` del repo SE PROPAGA
///   tal cual (RNF-09: jamás atrapar/traducir — el backend es el único
///   árbitro, §5.2): `try/finally` solo garantiza que el estado
///   `cancelando` baje SIEMPRE.
class MisReservasMovilViewModel extends ChangeNotifier {
  // El `ignore` apaga `prefer_initializing_formals` A PROPÓSITO: los
  // parámetros llegan con los nombres PÚBLICOS de la firma congelada
  // §5.3 (`repositorio`/`contextoCatalogo`, y el reloj `ahora` opcional
  // del RF-09) que la vista (M3) e inyección ya usan; los campos son
  // privados de la casa.
  MisReservasMovilViewModel({
    required ReservaRepo repositorio,
    required this.pacienteId,
    required List<VistaReserva> semillaPasadas,
    required List<TurnoReservable> contextoTurnos,
    required CatalogoReserva? contextoCatalogo,
    DateTime Function()? ahora,
  })  : _repositorio = repositorio, // ignore: prefer_initializing_formals
        _semilla = List.unmodifiable(semillaPasadas),
        _contextoTurnos = List.unmodifiable(contextoTurnos),
        _contextoCatalogo = contextoCatalogo, // ignore: prefer_initializing_formals
        _ahora = ahora ?? DateTime.now {
    // Sin filtros la lista es la semilla, en desc por fecha — EXACTO a F4
    // (portal `_segmentar`): el portal la entrega YA desc, así que el
    // re-sort es idempotente de presentación (cero lecturas del repo:
    // regla §6 M2 «sin filtros ⇒ semilla del portal, cero HTTP»).
    _pasadas = _semillaEnDesc();
  }

  /// Modo AUTÓNOMO (plan móvil 10, decisión 4 de §5 — ETA 2): constructor
  /// para la PESTAÑA «Reservas», que carga sus datos POR SU CUENTA. NO
  /// recibe semillas: `montar()` hace la ÚNICA lectura inicial
  /// (`obtenerReservasPaciente` + segmentación F4) y trae el contexto de
  /// nombres (catálogo + turnos del MISMO repo, misma resolución que el
  /// portal F7 — sin datos hardcodeados).
  ///
  /// - [repositorio]: la instancia compartida del shell (`reservas` en
  ///   `rutas_roles.dart`); sin inyección el default es la MISMA fábrica
  ///   `crearReservaRepo()` (HTTP por defecto, `MEDISYNC_DEMO=true` el
  ///   mock) — igual criterio que portal/historia clínica.
  /// - [pacienteId] (RN-08): `usuarioId` de la sesión real; null →
  ///   identidad demo (`pacienteDemoId`), la convención del portal. En HTTP
  ///   el backend lo IGNORA (resuelve por token).
  /// - [ahora]: reloj inyectable de la segmentación F4 (mismo patrón del
  ///   portal: tests/demo deterministas; el mock fija su reloj).
  ///
  /// Estados del montaje: [cargandoInicial] true desde acá → tras
  /// [montar] `listo` (listas servidas) o [errorInicial] (banner +
  /// [reintentar], patrón F5). El constructor semilla NO se ve afectado:
  /// su `cargandoInicial` es false SIEMPRE (no tiene montaje).
  MisReservasMovilViewModel.autonomo({
    ReservaRepo? repositorio,
    String? pacienteId,
    DateTime Function()? ahora,
  })  : _repositorio = repositorio ?? crearReservaRepo(),
        pacienteId = pacienteId ?? pacienteDemoId,
        _ahora = ahora ?? DateTime.now {
    // El montaje arranca en vuelo (vista con spinner hasta el primer
    // `montar()` resuelto).
    _cargandoInicial = true;
  }

  final ReservaRepo _repositorio;

  /// Reloj de las fechas compuestas de la recarga de «Próximas» (corte D2:
  /// `desde = HOY`). Inyectable — MISMO patrón del portal y del VM web
  /// («hoy» fijado lejos de la fecha real en tests): sin inyección una
  /// fecha demo fija del mock deja de ser «próxima» cuando el día real la
  /// alcanza (F8: reloj inyectable, plan Móvil 4 portal bug 6/11/2026).
  final DateTime Function() _ahora;

  /// Paciente de la lectura (RN-08, igual que el portal): `usuarioId` de la
  /// sesión real; en HTTP el backend lo IGNORA (resuelve por token) y solo
  /// alimenta al mock/demo.
  final String pacienteId;

  /// Semilla de «Pasadas» sin filtros (desc): la lista que el portal YA
  /// calculó (modo semilla, arranque gratuito de la hoja) o la que [montar]
  /// calcula por su cuenta (modo autónomo: ES la segmentación F4 de la
  /// última lectura). Mutable solo porque el modo autónomo la reasigna al
  /// recargar.
  List<VistaReserva> _semilla = const [];

  /// Contexto de nombres (RN-08): turnos de la agenda del MISMO repo; el
  /// médico/consultorio/especialidad se resuelven por `turnoId`. En modo
  /// semilla llega por constructor; en autónomo lo trae [montar]
  /// (`listarTurnosHabilitados`).
  List<TurnoReservable> _contextoTurnos = const [];

  /// Catálogo del MISMO repo (null ⇒ todo cae a los fallbacks «`#<id>`»
  /// de `VistaReserva`, sin inventar datos). En modo
  /// semilla llega por constructor; en autónomo lo trae [montar]
  /// (`cargarCatalogo`).
  CatalogoReserva? _contextoCatalogo;

  /// true SOLO en modo autónomo mientras vuela el montaje (la consulta
  /// inicial de [montar]): la vista muestra SU estado de carga. En modo
  /// semilla es false SIEMPRE (el arranque es gratuito, §7.2).
  bool _cargandoInicial = false;

  /// Mensaje del banner del montaje FALLIDO (modo autónomo:
  /// `mensajeDeBackend` del `ApiError` tal cual — RNF-09). null = montaje
  /// listo (o modo semilla, que jamás monta). La vista muestra banner +
  /// [reintentar]; las listas previas (de un montaje anterior exitoso) NO
  /// se descartan al fallar una recarga.
  String? _errorInicial;

  /// Modo autónomo: true cuando el contexto de nombres ya trajo el repo
  /// (catálogo + turnos). «Sin segunda carga del catálogo si el VM ya lo
  /// trae»: los [montar] siguientes RECONSULTAN el historial (frescura del
  /// `didPopNext`) pero SALTEAN el contexto si este flag ya está arriba.
  bool _contextoCargado = false;

  FiltroHistorialReservas? _filtros;

  /// Criterio de orden elegido en «Pasadas» (null = «Por fecha», default).
  CriterioOrdenReservas? _criterioPasadas;

  /// Filtros de «Próximas» (null = sin filtros). Se aplican en el CLIENTE
  /// sobre la lista de próximas ya cargada (ver [proximasVisibles]).
  FiltroHistorialReservas? _filtrosProximas;

  /// Criterio de orden elegido en «Próximas» (null = «Por fecha»).
  CriterioOrdenReservas? _criterioProximas;
  List<VistaReserva> _pasadas = const [];
  bool _cargando = false;
  String? _error;
  bool _disposed = false;

  /// Estado de cancelación (RF-09, §6 M2): [cancelando] true SOLO mientras
  /// vuela el `DELETE` (+ su recarga de próximas); [reservaCancelandoId]
  /// fija QUÉ fila muestra el spinner (las demás quedan igual — la vista
  /// M3 decide). Se resetean SIEMPRE en el `finally` de [cancelarReserva].
  bool _cancelando = false;
  int? _reservaCancelandoId;

  /// Reservas del corte «Próximas» (D2: `desde = HOY` inclusivo del repo,
  /// asc — el orden ENTREGADO se confía, igual que `_segmentar`). En modo
  /// semilla es `const` hasta la PRIMERA [cancelarReserva]: la hoja muestra
  /// la semilla del portal (`widget.reservas`) y el getter solo pasa a
  /// alimentarla cuando la recarga del RF-09 trae datos frescos (M3). En
  /// modo autónomo [montar] la escribe desde el arranque. SIN filtros del
  /// usuario: es la lectura del historial que la cancelación necesita,
  /// separada del estado `pasadas` (la consulta de filtros del RF-10 NO
  /// la toca — solapas independientes, cero regresión RF-10).
  List<VistaReserva> _proximas = const [];

  /// Compañero de [_proximas] (hallazgo revisión #2): true desde la
  /// PRIMERA recarga exitosa de «Próximas», SIEMPRE (aunque la lista venga
  /// vacía — entonces el estado vacío de la solapa reemplaza a la semilla
  /// stale). Vea [recargoProximas].
  bool _recargoProximas = false;

  /// Guard de época (H1): monotónico; cada consulta NUEVA incrementa el
  /// token. Una consulta con token distinto al vigente, al resolver, se
  /// descarta entera (sin resultado, sin error, sin spinner ni notificar).
  int _epoca = 0;

  /// Filtros vigentes (null = sin filtros ⇒ semilla, cero HTTP).
  FiltroHistorialReservas? get filtros => _filtros;

  /// true SOLO mientras vuela el MONTAJE del modo autónomo (la lectura
  /// inicial de [montar]): la vista de la pestaña muestra SU estado de
  /// carga en lugar del panel. En modo semilla es false SIEMPRE (no hay
  /// montaje — apertura gratuita §7.2).
  bool get cargandoInicial => _cargandoInicial;

  /// Mensaje del banner del montaje fallido del modo autónomo
  /// (`mensajeDeBackend` tal cual — RNF-09). null = montaje listo (o modo
  /// semilla). Con mensaje, la vista muestra banner + [reintentar] (que
  /// re-ejecuta [montar]).
  String? get errorInicial => _errorInicial;

  /// true SOLO durante la consulta del repo con filtros activos (la
  /// apertura y el limpiado son locales: jamás activan el spinner).
  bool get cargando => _cargando;

  /// Mensaje del banner de error (`mensajeDeBackend` del `ApiError`
  /// tal cual — RNF-09). null = estado listo.
  String? get error => _error;

  /// Solapa «Pasadas»: sin filtros, la semilla en desc; con filtros, el
  /// resultado del repo ya segmentado (AQUÍ el orden lo entregó el
  /// contrato — se confía, SIN re-sort, igual que `panel_reservas`). Con
  /// criterio «Creadas recientemente» se re-ordena en el cliente por `id`
  /// en la dirección vigente.
  List<VistaReserva> get pasadas => List.unmodifiable(
    criterioPasadas == CriterioOrdenReservas.creacion
        ? ordenarReservas(
            _pasadas,
            criterio: CriterioOrdenReservas.creacion,
            direccion: direccionPasadas,
          )
        : _pasadas,
  );

  /// Criterio de orden vigente de «Pasadas» (default «Por fecha»).
  CriterioOrdenReservas get criterioPasadas =>
      _criterioPasadas ?? CriterioOrdenReservas.fecha;

  /// Dirección vigente de «Pasadas»: la de los filtros o el default del
  /// backend (DESC — las más recientes primero).
  OrdenHistorial get direccionPasadas =>
      _filtros?.orden ?? OrdenHistorial.descendente;

  /// Cambia el criterio de orden de «Pasadas». NO consulta: el orden por
  /// creación se aplica en el cliente (getter [pasadas]).
  void cambiarCriterioPasadas(CriterioOrdenReservas criterio) {
    if (_criterioPasadas == criterio) return;
    _criterioPasadas = criterio;
    _notificar();
  }

  /// Filtros vigentes de «Próximas» (null = sin filtros).
  FiltroHistorialReservas? get filtrosProximas => _filtrosProximas;

  /// Criterio de orden vigente de «Próximas» (default «Por fecha»).
  CriterioOrdenReservas get criterioProximas =>
      _criterioProximas ?? CriterioOrdenReservas.fecha;

  /// Dirección vigente de «Próximas» (default ASC — la más próxima primero).
  OrdenHistorial get direccionProximas =>
      _filtrosProximas?.orden ?? OrdenHistorial.ascendente;

  /// true si el usuario movió algún filtro u orden de «Próximas».
  bool get hayFiltrosProximasActivos =>
      filtroHistorialActivo(_filtrosProximas) || _criterioProximas != null;

  /// Aplica filtros a «Próximas» (especialidad, rango, dirección). Es
  /// LOCAL: la lista de próximas ya está completa en memoria, así que no
  /// hay consulta al repo.
  void aplicarFiltrosProximas(FiltroHistorialReservas nuevos) {
    _filtrosProximas = filtroHistorialActivo(nuevos) ? nuevos : null;
    _notificar();
  }

  /// Cambia el criterio de orden de «Próximas» (local, sin consulta).
  void cambiarCriterioProximas(CriterioOrdenReservas criterio) {
    if (_criterioProximas == criterio) return;
    _criterioProximas = criterio;
    _notificar();
  }

  /// «Limpiar filtros» de «Próximas»: vuelve a todas, «Por fecha» asc.
  void limpiarFiltrosProximas() {
    _filtrosProximas = null;
    _criterioProximas = null;
    _notificar();
  }

  /// Lista de «Próximas» que se muestra: [base] (la semilla del portal o
  /// [proximas] del VM, según quién la provea) filtrada y ordenada con los
  /// filtros y el criterio vigentes de la solapa.
  List<VistaReserva> proximasVisibles(List<VistaReserva> base) =>
      List.unmodifiable(
        ordenarReservas(
          filtrarReservas(base, _filtrosProximas),
          criterio: criterioProximas,
          direccion: direccionProximas,
        ),
      );

  /// true SOLO mientras vuela la cancelación (el DELETE del RF-09 con su
  /// recarga de próximas): el botón de la fila en vuelo muestra spinner.
  bool get cancelando => _cancelando;

  /// Id de la reserva en cancelación EN VUELO (null = ninguna): qué fila
  /// dibuja el spinner; las demás filas quedan como estaban.
  int? get reservaCancelandoId => _reservaCancelandoId;

  /// Solapa «Próximas» ya RECARGADA por el RF-09 (corte D2: todo lo que
  /// es fecha ≥ HOY, el estado es solo badge — la futura cancelada sigue
  /// acá con «Cancelada»): lista ASC como la ENTREGA el repo (cero
  /// re-sort). Vacía hasta la primera recarga (la hoja arranca con la
  /// semilla del portal — apertura gratuita §7.2).
  List<VistaReserva> get proximas => List.unmodifiable(_proximas);

  /// true si AL MENOS UNA recarga de «Próximas» del RF-09 terminó OK (§6
  /// M2): la hoja distingue «NUNCA hubo recarga ⇒ semilla del portal» de
  /// «la recarga TERMINÓ y dio lista vacía ⇒ estado vacío normal de la
  /// solapa» (nunca la semilla stale, que aún vería activa una reserva
  /// ya cancelada — hallazgo revisión #2). Se sube SOLO al final de una
  /// lectura exitosa; un `ApiError` de la recarga lo deja como estaba
  /// (el diálogo queda abierto con su banner y la hoja ni se entera).
  bool get recargoProximas => _recargoProximas;

  /// Opciones del dropdown de especialidad («Todas» lo agrega la vista):
  /// del catálogo POR CONTEXTO; sin catálogo, vacío (M3 deshabilita).
  List<ReferenciaEspecialidad> get opcionesEspecialidad =>
      _contextoCatalogo?.especialidades ?? const [];

  /// Habilita «Limpiar filtros» y el texto de vacío en la vista («Pasadas»):
  /// algún filtro del repo o un criterio de orden elegido.
  bool get hayFiltrosActivos =>
      filtroHistorialActivo(_filtros) || _criterioPasadas != null;

  /// Avisa solo si el VM sigue vivo: la consulta puede resolver después
  /// de un `dispose()` (con repo HTTP el `Future` termina tarde) — mismo
  /// guard del portal (plan móvil 0) y de la historia clínica (F5).
  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  /// Setea los filtros y consulta el repo con ESOS parámetros (ÚNICO
  /// camino HTTP). Con un record sin ningún campo activo (§5.2) cae a la
  /// semilla SIN consulta, «como limpiar»: `_filtros = null` (NO un record
  /// vacío — invariante §5.3 «null ⇒ sin filtros») y el token de época se
  /// incrementa para descartar consultas en vuelo (guard H1).
  Future<void> aplicarFiltros(FiltroHistorialReservas nuevos) async {
    if (!filtroHistorialActivo(nuevos)) {
      // Record vacío: sin filtros — el getter expone `null`, no un record
      // con campos null de todos modos (mismo estado que limpiarFiltros).
      _filtros = null;
      _epoca++; // cualquier consulta en vuelo queda huérfana (guard H1)
      _restaurarSemilla();
      return;
    }
    _filtros = nuevos;
    // Token capturado ANTES del `await`: si llega otro
    // aplicarFiltros/limpiarFiltros/reintentar, éste será el vigente.
    final epoca = ++_epoca;
    await _consultar(nuevos, epoca);
  }

  /// Vuelve a la semilla SIN consulta (criterio §7.1): «Limpiar filtros»
  /// restaura el historial completo que el portal ya tenía. Incrementa el
  /// token de época: las consultas en vuelo quedan huérfanas y su
  /// respuesta (o error) NO pisa la semilla ni el estado limpio (guard H1).
  Future<void> limpiarFiltros() async {
    _epoca++;
    _filtros = null;
    _criterioPasadas = null;
    _restaurarSemilla();
  }

  /// Montaje del modo AUTÓNOMO (ETA 2): la pestaña «Reservas» calcula su
  /// propia semilla leyendo DIRECTO del repo — replicando el arranque del
  /// portal (F7) pero sin depender de él:
  ///
  ///   1. UNA consulta `obtenerReservasPaciente` ([pacienteId], RN-08);
  ///   2. el CONTEXTO de nombres del MISMO repo (`cargarCatalogo` +
  ///      `listarTurnosHabilitados`, como `cargar()` del portal) — SOLO en
  ///      el primer montaje exitoso (`_contextoCargado`): las recargas
  ///      posteriores (reintentar / `didPopNext` de la vista) reconsultan
  ///      el historial pero NO repiten la carga del catálogo si el VM ya
  ///      lo trae; si el contexto FALLA (ApiError asimilado) la segmentación
  ///      sigue con los fallbacks «`#<id>`» de `VistaReserva` (accesorio,
  ///      mismo criterio del portal);
  ///   3. segmentación F4 (mismo corte que `_segmentar` del portal):
  ///      próximas = RESERVADO ∧ fecha ≥ hoy, asc · pasadas = el resto,
  ///      desc — la pasadas quedan como SEMILLA (los filtros RF-10 y
  ///      `limpiarFiltros` trabajan sobre ella) y `_proximas` se escribe
  ///      con `recargoProximas = true` (el panel muestra SIEMPRE la lista
  ///      del VM, jamás una semilla stale).
  ///
  /// Estados: sube [cargandoInicial] y limpia [errorInicial] al entrar; al
  /// resolver marca listo (o [errorInicial] con `mensajeDeBackend` tal
  /// cual — RNF-09). Guard de ÉPOCA (H1): captura el token ANTES del
  /// `await` y descarta el resultado si un [montar]/[aplicarFiltros]/
  /// [limpiarFiltros] posterior lo dejó huérfano (sin estados fantasma).
  /// El modo semilla NO llama `montar` (la hoja/historia clínica no lo
  /// usan; su arranque es gratuito).
  Future<void> montar() async {
    final epoca = ++_epoca;
    _cargandoInicial = true;
    _errorInicial = null;
    _notificar();
    // Historial y contexto son independientes: se lanzan juntos y se esperan
    // en el mismo orden de antes (ver pedidoAnticipado).
    final pedidoHistorial = pedidoAnticipado(
      () => _repositorio.obtenerReservasPaciente(pacienteId),
    );
    final pedidoCatalogo = _contextoCargado
        ? null
        : pedidoAnticipado(() => _repositorio.cargarCatalogo());
    final pedidoTurnos = _contextoCargado
        ? null
        : pedidoAnticipado(() => _repositorio.listarTurnosHabilitados());
    try {
      final historial = await pedidoHistorial;
      if (epoca != _epoca) return; // época abandonada: descartar SIN notificar
      if (pedidoCatalogo != null && pedidoTurnos != null) {
        try {
          _contextoCatalogo = await pedidoCatalogo;
          _contextoTurnos = List.unmodifiable(await pedidoTurnos);
          _contextoCargado = true;
        } on ApiError catch (_) {
          // El contexto es ACCESORIO de la presentación: sin él las vistas
          // caen a los fallbacks `#<id>` de `VistaReserva` (portal F7).
        }
        if (epoca != _epoca) return;
      }
      // Segmentación F4 (corte del portal `_segmentar`, plan Móvil 6 §5.2):
      // próximas = RESERVADO ∧ fecha ≥ hoy (asc); pasadas = el resto (desc,
      // la semilla de «Pasadas»). «Hoy» es la fecha local SIN hora — una
      // reserva de HOY con RESERVADO sigue siendo «próxima».
      final hoy = _ahora();
      final hoySolo = DateTime(hoy.year, hoy.month, hoy.day);
      final proximas = <VistaReserva>[];
      final pasadas = <VistaReserva>[];
      for (final reserva in historial) {
        final vista = _vistaDe(reserva);
        final vencida = reserva.fecha.isBefore(hoySolo);
        if (reserva.estado == EstadoReserva.RESERVADO && !vencida) {
          proximas.add(vista);
        } else {
          pasadas.add(vista);
        }
      }
      proximas.sort((a, b) => a.reserva.fecha.compareTo(b.reserva.fecha));
      pasadas.sort((a, b) => b.reserva.fecha.compareTo(a.reserva.fecha));
      _semilla = List.unmodifiable(pasadas);
      // Desc idempotente de presentación (idéntico al constructor semilla).
      _pasadas = _semillaEnDesc();
      _proximas = List.unmodifiable(proximas);
      // Lectura inicial EXITOSA del VM: el panel muestra `proximas` SIEMPRE
      // (nunca una lista de la vista fuera de fase).
      _recargoProximas = true;
      _cargandoInicial = false;
    } on ApiError catch (errorDeApi) {
      if (epoca != _epoca) return; // ni banner de un montaje abandonado
      _errorInicial = errorDeApi.mensajeDeBackend;
    } finally {
      if (epoca == _epoca) {
        _cargandoInicial = false;
        _notificar();
      }
    }
  }

  /// Vista de presentación con el contexto de nombres del VM (mismo
  /// espíritu que `vistaDe` del portal F7: los NOMBRES vienen del
  /// catálogo/turnos del repo, jamás hardcodeados).
  VistaReserva _vistaDe(Reserva reserva) => VistaReserva(
        reserva,
        turnos: _contextoTurnos,
        catalogo: _contextoCatalogo,
      );

  /// Reintento del banner (F5): recarga con los filtros vigentes. Sin
  /// filtros activos no hay consulta que reintentar (la lista es la
  /// semilla local, que jamás falló) — cero HTTP. En modo autónomo, si el
  /// MONTAJE falló ([errorInicial] con mensaje) el reintento re-ejecuta
  /// [montar] (es la query que falló — la lectura inicial del repo).
  Future<void> reintentar() async {
    if (_errorInicial != null) {
      await montar();
      return;
    }
    final filtros = _filtros;
    if (!filtroHistorialActivo(filtros)) return;
    final epoca = ++_epoca;
    await _consultar(filtros!, epoca);
  }

  /// Cancelación de la reserva (RF-09, §6 M2): `DELETE /api/reservas/{id}`
  /// vía `ReservaRepo.cancelarReserva` — MISMO criterio de paciente que la
  /// consulta del RF-10 ([pacienteId], el `usuarioId` de la sesión real /
  /// demo; en HTTP el backend lo IGNORA — resuelve por token, RN-08).
  ///
  /// Secuencia EXACTA:
  ///   1. subir `cancelando` + fijar `reservaCancelandoId` (spinner en esa
  ///      fila) y notificar;
  ///   2. `DELETE` al repo con el `pacienteId` del VM;
  ///   3. en ÉXITO: recarga «Próximas» ([_recargarProximas], la MISMA
  ///      consulta `historialReservasPaciente` del VM) y notifica;
  ///   4. SIEMPRE (`finally`): bajar el estado de cancelación y notificar.
  ///
  /// El `ApiError` del repo (409 fuera de plazo / ya cancelada o orden
  /// emitida, 404 inexistente, 401/403 sesión, 5xx, red) SE PROPAGA tal
  /// cual — RNF-09 (§5.2): el `catch` es de LA VISTA (diálogo M3 con
  /// `BannerMensaje(error)` y `mensajeDeBackend` sin traducir). Jamás se
  /// reempaqueta ni se decide por su cuenta que «falló el plazo»: el
  /// backend es el único árbitro. El `try/finally` NO atrapa el error
  /// NUNCA — solo garantiza que `cancelando`/`reservaCancelandoId` bajen
  /// SIEMPRE (exitoso, fallido o recarga fallida: el spinner jamás queda
  /// pegado).
  /// [reservaId] es el id numérico del contrato (el «`MS-<id>`» de la
  /// presentación es SOLO formato de la fila).
  Future<void> cancelarReserva({required int reservaId}) async {
    _cancelando = true;
    _reservaCancelandoId = reservaId;
    _notificar();
    try {
      await _repositorio.cancelarReserva(
        pacienteId,
        reservaId: reservaId,
      );
      // Éxito (204 sin cuerpo): el estado demo/backend cambió — las
      // «Próximas» ya no reflejan la realidad hasta recargar (criterio D2
      // del plan web y §7.2: la fila futura SIGUE en Próximas, con el
      // badge «Cancelada» que trae la fila fresca del repo).
      await _recargarProximas();
    } finally {
      _cancelando = false;
      _reservaCancelandoId = null;
      _notificar();
    }
  }

  /// Consulta del repo con filtros (F5): `cargando` arriba, banner limpio
  /// y — si falla — la lista previa queda INTACTA; `cargando=false` corre
  /// SIEMPRE (`finally`). El `ApiError` se asimila SOLO para el banner:
  /// el mensaje viaja `mensajeDeBackend` tal cual (RNF-09). Todo se aplica
  /// SOLO si [epoca] sigue siendo la vigente (guard H1): la respuesta de
  /// una época abandonada se descarta entera, sin estados fantasma.
  Future<void> _consultar(
    FiltroHistorialReservas filtros,
    int epoca,
  ) async {
    bool vigente() => epoca == _epoca;
    _cargando = true;
    _error = null;
    _notificar();
    try {
      final historial = await _repositorio.historialReservasPaciente(
        pacienteId,
        filtros: filtros,
      );
      if (!vigente()) return; // época abandonada: descartar SIN notificar
      _pasadas = List.unmodifiable(_segmentar(historial));
    } on ApiError catch (errorDeApi) {
      if (!vigente()) return; // ni banner de una query ya abandonada
      _error = errorDeApi.mensajeDeBackend;
    } finally {
      if (vigente()) {
        _cargando = false;
        _notificar();
      }
    }
  }

  /// Recarga de «Próximas» del RF-09 (§6 M2): REUSA la consulta de filtros
  /// del VM (`historialReservasPaciente`) con el corte D2 de la web («Próximas» ⇒
  /// `desde = HOY` inclusivo, SIN re-segmentar acá: el estado es SOLO
  /// badge y una futura cancelada sigue en la solapa con «Cancelada»),
  /// orden ASC (D3: «la más próxima primera» — el orden ENTREGADO se
  /// confía, igual que `_segmentar`; cero re-sort) y la MISMA resolución
  /// de nombres por contexto del VM (`_contextoTurnos` +
  /// `_contextoCatalogo`).
  ///
  /// El `ApiError` PROPAGA sin atrapar (RNF-09): quien llama
  /// ([cancelarReserva], vi) decide cómo lo muestra. Escribe SOLO
  /// `_proximas` — la consulta de filtros del RF-10 (`pasadas`, banner,
  /// época) jamás la toca y esta jamás toca aquellos: solapas
  /// independientes, cero regresión.
  Future<void> _recargarProximas() async {
    final hoy = _ahora();
    final hoySolo = DateTime(hoy.year, hoy.month, hoy.day);
    final historial = await _repositorio.historialReservasPaciente(
      pacienteId,
      filtros: (
        especialidadId: null,
        desde: hoySolo,
        hasta: null,
        orden: OrdenHistorial.ascendente,
      ),
    );
    _proximas = List.unmodifiable(
      [
        for (final reserva in historial)
          VistaReserva(
            reserva,
            turnos: _contextoTurnos,
            catalogo: _contextoCatalogo,
          ),
      ],
    );
    // Lectura EXITOSA: hubieron datos frescos (aunque vacíos) — la vista
    // puede ya NO volver a la semilla del portal (hallazgo revisión #2).
    _recargoProximas = true;
    _notificar();
  }

  /// Lista de «Pasadas» sin filtros: la semilla desc por fecha (mismo
  /// comparador del portal, F4).
  List<VistaReserva> _semillaEnDesc() => List.unmodifiable(
        [..._semilla]..sort((a, b) => b.reserva.fecha.compareTo(a.reserva.fecha)),
      );

  /// Vuelve a la semilla: lista desc de nuevo, banner limpio y spinner
  /// abajo — SIN tocar el repo (la semilla es local, jamás fue una
  /// consulta que fallara). Baja `cargando` AQUÍ porque la guard de la
  /// época abandonada (H1) NO dejará que la consulta huérfana lo haga en
  /// su `finally`: si no, el spinner quedaría pegado tras un limpiar
  /// durante el vuelo.
  void _restaurarSemilla() {
    _cargando = false;
    _error = null;
    _pasadas = _semillaEnDesc();
    _notificar();
  }

  /// Segmentación F4 (plan Móvil 6 §5.2): DELEGA en el helper público
  /// `pasadasDelHistorial` — su cuerpo era EXACTamente el de este helper:
  /// queda TODO lo que NO es (RESERVADO y fecha ≥ hoy), preservando el
  /// orden en que llega el repo (ningún re-sort; el asc/desc ya lo aplicó
  /// el servidor/mock). El contexto de nombres (`_vistaDe` de F4) es el
  /// turno+catálogo que el helper recibe.
  List<VistaReserva> _segmentar(List<Reserva> historial) => pasadasDelHistorial(
        historial: historial,
        turnos: _contextoTurnos,
        catalogo: _contextoCatalogo,
      );

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
