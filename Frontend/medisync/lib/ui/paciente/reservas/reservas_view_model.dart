import 'package:flutter/foundation.dart';

import '../../../data/repositories/crear_reserva_repo.dart';
import '../../../data/repositories/datos_demo_paciente.dart';
import '../../../data/repositories/reserva_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/pedido_anticipado.dart';
import '../../../domain/models/catalogo_reserva.dart';
import '../../../domain/models/disponibilidad.dart';
import '../../../domain/models/filtro_historial.dart';
import '../movil/presentacion_reserva.dart';
import '../../../l10n/idioma_app.dart';

/// Pestañas de «Reservas» (plan RF-10 web D2): la SEGMENTACIÓN la hace el
/// backend por FECHA pura — «Próximas» consulta con `desde = HOY` (inclusivo;
/// también las de hoy) y «Pasadas» con `hasta = AYER`. El estado se muestra
/// solo como badge (`EstadoReserva.etiqueta`): una reserva futura CANCELADA
/// figura en «Próximas» con «Cancelada» y NINGUNA reserva queda fuera de
/// ambas pestañas. Se difiere a propósito del corte F4 del móvil (acá el
/// backend ya corta y el cliente NO re-segmenta).
enum VistaReservas { proximas, pasadas }

/// Slot de resultado servido por solapa (D10): el filtro compuesto de la
/// última consulta aplicada en ESA solapa, su listado y su banner (error
/// no nulo si falló — con lista previa intacta). Record congelado: la
/// igualdad de `filtro` es por valor (composición solapa+filtros+orden).
typedef _Servido = ({
  FiltroHistorialReservas filtro,
  List<VistaReserva> reservas,
  String? error,
});

/// ViewModel de la pestaña de escritorio «Reservas» (RF-10, plan web D4
/// patrón F5): máquina de estados `cargando / error(banner) / listo` sobre
/// pestaña activa + filtros del usuario.
///
/// - ESCRITORIO PURO: NO hay semilla del portal (D4) — el ARRANQUE ya
///   dispara la consulta HTTP/mock con el filtro compuesto por corte de
///   pestaña (`MisReservasMovilViewModel` no se reusa: está anclado a las
///   solapas y a la semilla sin-HTTP del portal).
/// - UNA consulta por acción: carga inicial, cambio de pestaña, cambio de
///   cada filtro, «Limpiar» y «Reintentar» componen el record
///   `FiltroHistorialReservas` (congelado §8) y llaman al repo UNA vez.
/// - ORDEN (D3): default presupuesto por pestaña (Próximas ⇒ ASC = «la más
///   próxima primera», Pasadas ⇒ DESC = «la más reciente primera», copy del
///   mockup). El usuario puede sobreescribirlo con el selector y su elección
///   PREVALECE y se CONSERVA mientras navegue; solo «Limpiar filtros» la
///   devuelve al default (M3).
/// - FECHAS (D2 fixture + D9): el corte de la pestaña SIEMPRE viaja
///   (`desde = hoy` floor en Próximas / `hasta = ayer` ceiling en Pasadas,
///   inclusivos, parte-date). El usuario solo puede RESTRINGSIR acá dentro:
///   un rango custom de la otra dirección queda clamped al corte (la UI a su
///   vez congela los límites del picker en el corte de la pestaña, para no
///   ofrecer estados imposibles como «Próximas con hasta ayer»).
/// - Errores (RNF-09): `on ApiError catch` toma `mensajeDeBackend` tal cual
///   y la lista previa NO se descarta — el banner vive ENCIMA del listado.
/// - Guard de ÉPOCA (H1): cada consulta captura su token ANTES del `await`;
///   una respuesta de una época abandonada se descarta ENTERA (sin lista,
///   sin banner, sin spinner, sin notificar).
/// - Contexto de nombres (D5): catálogo + turnos del MISMO repo se cargan
///   al montar (accesorio: un `ApiError` cae a los fallbacks «`#<id>`» de
///   `VistaReserva`, nada hardcodeado).
/// - Compartido del shell (D10): la única instancia vive a nivel del
///   router (como el repo `reservas` y `NovedadesViewModel`) y la
///   CONSTRUCCIÓN es gratis (ninguna consulta en el constructor): la
///   entrada del montaje es `montar()`, que consulta SOLO si el VM nunca
///   consultó; regresar a la pestaña vuelve a atar el mismo estado con
///   CERO llamadas. El filtro compuesto YA SERVIDO en la solapa activa
///   (misma solapa + mismos filtros + mismo orden de la última consulta
///   aplicada) tampoco se re-consulta dentro de la sesión: cada solapa
///   consulta UNA vez su composición vigente (máximo un slot por solapa,
///   dos en total — sin doble maquinaria de cache por clave). El refresco
///   es DELIBERADO: cambio de solapa/filtros con composición nueva,
///   «Limpiar filtros» y «Reintentar» re-consultan como siempre.
class ReservasViewModel extends ChangeNotifier {
  ReservasViewModel({
    ReservaRepo? repositorio,
    this.pacienteId = pacienteDemoId,
    DateTime Function()? ahora,
  }) : _repositorio = repositorio ?? crearReservaRepo(),
       _ahora = ahora ?? DateTime.now;

  final ReservaRepo _repositorio;

  /// Paciente de la lectura (RN-08): `usuarioId` de la sesión real que pasa
  /// el shell (`pacienteIdDelShell()`); default demo sin sesión. En HTTP el
  /// backend lo IGNORA (resuelve por token) — solo alimenta al mock.
  final String pacienteId;

  /// Reloj determinista para el corte de fechas («hoy»/«ayer» de D2).
  /// Inyectable: los tests fijan su «hoy» a 2030-05-10 lejos de la fecha
  /// real, como en la hoja móvil.
  final DateTime Function() _ahora;

  VistaReservas _solapa = VistaReservas.proximas;
  int? _especialidad;
  DateTime? _desdeCustom;
  DateTime? _hastaCustom;
  OrdenHistorial? _ordenElegido;
  CriterioOrdenReservas? _criterioElegido;
  List<VistaReserva> _reservas = const [];
  List<TurnoReservable> _turnos = const [];
  CatalogoReserva? _catalogo;
  bool _cargando = false;
  String? _error;
  String? _avisoExito;
  bool _disposed = false;

/// Guard de época (H1): monotónico; cada consulta NUEVA incrementa el
/// token y la respuesta huérfana se descarta entera al resolver.
int _epoca = 0;

/// Época en la que se llamó a [reiniciar] por última vez: mientras
/// `_epoca` sea igual, el VM no consultó nada para la sesión actual.
int _epocaDelReinicio = 0;

/// true si el VM todavía no consultó para la sesión actual (recién creado
/// o recién reiniciado).
bool get _sinConsultar => _epoca == _epocaDelReinicio;

/// Filtro compuesto YA SERVIDO por solapa (D10): filtro + listado +
/// banner de error de la última consulta aplicada EN ESA SOLAPA. Máximo
/// un slot por solapa (dos en total y las solapas son un enum cerrado):
/// el mínimo para «no repetir EL MISMO filtro compuesto que ya está
/// servido» sin maquinaria de cache por clave. El slot de la solapa
/// ACTIVA es exactamente el estado visible del VM (lista + banner), así
/// que volver a una solapa servida es restaurar SU slot, no reconsultar.
final Map<VistaReservas, _Servido> _servidos = {};

  /// Pestaña activa (Próximas al montar; D2 la pestaña default).
  VistaReservas get solapa => _solapa;

  /// true mientras vuela la consulta (también la del arranque, que en web
  /// SIEMPRE consulta — sin semilla).
  bool get cargando => _cargando;

  /// Mensaje del banner (`mensajeDeBackend` tal cual — RNF-09). null = listo.
  String? get error => _error;

  /// Aviso de ÉXITO de la última cancelación (RF-09): «La reserva fue
  /// cancelada.» — la vista lo pinta encima del listado (`TipoBanner.exito`)
  /// y se limpia en la PRÓXIMA consulta (`_consultar` lo resetea).
  String? get avisoExito => _avisoExito;

  /// Listado. Con criterio «Por fecha» es el orden ENTREGADO por el repo
  /// (sin re-sort: la query ya pidió la dirección). Con «Creadas
  /// recientemente» se ordena en el cliente por `id` (orden de creación) en
  /// la dirección vigente.
  List<VistaReserva> get reservas => List.unmodifiable(
    criterioEfectivo == CriterioOrdenReservas.creacion
        ? ordenarReservas(
            _reservas,
            criterio: CriterioOrdenReservas.creacion,
            direccion: ordenEfectivo,
          )
        : _reservas,
  );

  /// Contexto ya cargado del MISMO repo (para `TarjetaReserva`).
  List<TurnoReservable> get turnos => List.unmodifiable(_turnos);

  /// Catálogo ya cargado (badge/nombres); null ⇒ fallbacks «`#<id>`».
  CatalogoReserva? get catalogo => _catalogo;

  /// Opciones del dropdown de especialidad («Todas» lo agrega la vista);
  /// vacío sin catálogo ⇒ la vista deshabilita (M3).
  List<ReferenciaEspecialidad> get opcionesEspecialidad =>
      _catalogo?.especialidades ?? const [];

  /// Filtro de especialidad vigente (null = «Todas»).
  int? get especialidadSeleccionada => _especialidad;

  /// Rango custom del usuario (null = el corte de la pestaña).
  DateTime? get desdeSeleccionada => _desdeCustom;
  DateTime? get hastaSeleccionada => _hastaCustom;

  /// Orden ELEGIDO por el usuario (null = el default D3 de la pestaña).
  OrdenHistorial? get ordenElegido => _ordenElegido;

  /// Reloj de presentación para el precheck del botón «Cancelar» (RF-09):
  /// el mismo reloj inyectable de las fechas de corte (`_ahora`) — la
  /// tarjeta lo usa al construirse (construirlo = leerlo, no capturarlo):
  /// los tests fijan su «ahora» y la evaluación queda determinista.
  DateTime get ahora => _ahora();

  /// Orden que va en la QUERY: el elegido por el usuario, o el default de
  /// la pestaña (D3: Próximas ASC — la más próxima primero; Pasadas DESC —
  /// la más reciente primero).
  OrdenHistorial get ordenEfectivo =>
      _ordenElegido ??
      (_solapa == VistaReservas.proximas
          ? OrdenHistorial.ascendente
          : OrdenHistorial.descendente);

  /// Criterio de orden vigente: el elegido o, por defecto, «Por fecha» (la
  /// fecha en que se realiza la consulta).
  CriterioOrdenReservas get criterioEfectivo =>
      _criterioElegido ?? CriterioOrdenReservas.fecha;

  /// true si el usuario movió ALGÚN filtro (habilita «Limpiar filtros» y
  /// cambia el texto del estado vacío de «Pasadas»).
  bool get hayFiltrosActivos =>
      _especialidad != null ||
      _desdeCustom != null ||
      _hastaCustom != null ||
      _ordenElegido != null ||
      _criterioElegido != null;

  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  /// Entrada del MONTAJE de la vista (D10). El VM vive a nivel del shell
  /// (única instancia, vida del router); la vista lo llama en cada
  /// `initState` en vez de construir uno propio:
  ///   * si el VM NUNCA consultó (época 0: sin datos, sin error, sin
  ///     consultas) → dispara `cargar()` (contexto D5 + primera consulta
  ///     con el corte D2 de la pestaña);
  ///   * si YA consultó (listo, error o consulta en vuelo) → NO
  ///     reconsulta: el solapa activa, filtros, lista o banner quedan tal
  ///     cual servidos (regresar a la pestaña = 0 llamadas al repo).
  Future<void> montar() {
    if (!_sinConsultar) return Future<void>.value();
    return cargar();
  }

  /// Vuelve al estado de recién creado. Lo llama el shell cuando cambia la
  /// sesión (cierre o inicio de sesión): el VM vive con el router, así que
  /// sin esto el siguiente usuario vería el listado, los filtros o el error
  /// de la sesión anterior (p. ej. «No se pudo validar la sesión» de una
  /// consulta hecha sin sesión) hasta tocar «Reintentar». Las consultas en
  /// vuelo quedan abandonadas por la época y el próximo [montar] consulta.
  void reiniciar() {
    _epocaDelReinicio = ++_epoca;
    _solapa = VistaReservas.proximas;
    _especialidad = null;
    _desdeCustom = null;
    _hastaCustom = null;
    _ordenElegido = null;
    _criterioElegido = null;
    _reservas = const [];
    _turnos = const [];
    _catalogo = null;
    _cargando = false;
    _error = null;
    _avisoExito = null;
    _servidos.clear();
    _notificar();
  }

  /// Montaje: contexto de nombres (accesorio) + PRIMERA consulta con el
  /// corte D2 de la pestaña (`desde = hoy`) y orden ASC (D3).
  ///
  /// F5 SIN HUECO: el pulso de carga se enciende SINCRÓNICAMENTE en el
  /// cuerpo, ANTES de CUALQUIER await (mismo criterio que el VM del
  /// portal móvil). Si no se hace así, la ventana de `_cargarContexto()`
  /// (catálogo + turnos: dos awaits del repo) deja `_cargando = false`
  /// con `_reservas` vacía y la vista pintaría el falso estado vacío
  /// («Todavía no tenés reservas…») hasta que `_consultar` suba el pulso.
  /// `montar()` corre desde `initState` (antes del primer build), así que
  /// el PRIMER frame ya ve el bloque de carga «Buscando sus reservas…» y
  /// JAMÁS el vacío mientras `cargando`. La re-subida de `_consultar`
  /// (redundante pero inofensiva) repite pulso y banner limpio; el dedup
  /// del slot servido (D10) apaga `cargando`/restaura solo cuando TODO
  /// ya estaba servido — ninguno pisa este arranque.
  Future<void> cargar() async {
    _cargando = true;
    _error = null; // banner limpio al arrancar (mismo criterio de _consultar)
    _notificar();
    // El contexto y el historial se piden a la vez; el listado se arma
    // recién con los dos (ver `contexto` en _consultar).
    final contexto = _cargarContexto();
    await _consultar(_filtroCompuesto(), contexto: contexto);
    await contexto;
  }

  /// Contexto de la agenda (D5): catálogo + turnos del MISMO repo. Acces
  /// de la presentación: si falla (`ApiError`), las tarjetas/los nombres
  /// caen a los fallbacks «`#<id>`» de `VistaReserva` y el dropdown se
  /// deshabilita — el listado NO se rompe (mismo criterio que el portal
  /// móvil).
  Future<void> _cargarContexto() async {
    final pedidoCatalogo = pedidoAnticipado(
      () => _repositorio.cargarCatalogo(),
    );
    final pedidoTurnos = pedidoAnticipado(
      () => _repositorio.listarTurnosHabilitados(),
    );
    try {
      _catalogo = await pedidoCatalogo;
      _turnos = await pedidoTurnos;
    } on ApiError catch (_) {
      _catalogo = null;
      _turnos = const [];
    }
  }

  /// Cambia de pestaña y re-consulta con el corte de la nueva (D2+M3):
  /// conserva especialidad y orden elegidos, y — D9 (default conservador) —
  /// RE-DERIVA el rango de fechas: se descarta el rango custom para evitar
  /// estados imposibles («Próximas» con `hasta = ayer`). Cambiar a la
  /// pestaña ya activa NO consulta (idempotente).
  Future<void> cambiarSolapa(VistaReservas nueva) async {
    if (nueva == _solapa) return;
    _solapa = nueva;
    _desdeCustom = null;
    _hastaCustom = null;
    await _consultar(_filtroCompuesto());
  }

  /// Filtro de especialidad (dropdown): null = «Todas». Una llamada con el
  /// valor vigente re-consulta igual (duplicado permitido, igual que la
  /// hoja móvil: sin cacheo).
  Future<void> cambiarEspecialidad(int? especialidadId) async {
    _especialidad = especialidadId;
    await _consultar(_filtroCompuesto());
  }

  /// Desde custom del usuario (date picker). El corte D2 SIEMPRE se
  /// aplica: en «Próximas» una [desde] anterior a hoy queda clamped a hoy
  /// (el backend sigue devolviendo SOLO futuras/presentes); en «Pasadas»
  /// el `desde` solo restringe hacia adelante (el `hasta = ayer` es el
  /// ceiling fijo de la pestaña).
  ///
  /// El valor `null` vuelve al default de la pestaña (borra el filtro).
  Future<void> cambiarDesde(DateTime? fecha) async {
    _desdeCustom = fecha;
    await _consultar(_filtroCompuesto());
  }

  /// Hasta custom del usuario (date picker). En «Pasadas» una [hasta]
  /// posterior a ayer queda clamped a ayer (el corte no afloja); en
  /// «Próximas» el `desde = hoy` es el floor y `hasta` restringe hacia
  /// adelante (la UI del picker lo acota igual). `null` vuelve al default.
  Future<void> cambiarHasta(DateTime? fecha) async {
    _hastaCustom = fecha;
    await _consultar(_filtroCompuesto());
  }

  /// Orden del usuario (pills del mockup): sobreescribe el default D3 de
  /// la pestaña y SE CONSERVA entre pestañas (M3); «Limpiar filtros» es lo
  /// único que lo devuelve al default.
  Future<void> cambiarOrden(OrdenHistorial orden) async {
    _ordenElegido = orden;
    await _consultar(_filtroCompuesto());
  }

  /// Criterio de orden del usuario («Creadas recientemente» / «Por
  /// fecha»). Se conserva entre pestañas como la dirección; «Limpiar
  /// filtros» lo devuelve a «Por fecha». NO consulta: el orden por creación
  /// se aplica en el cliente sobre la lista ya servida (getter [reservas]).
  void cambiarCriterio(CriterioOrdenReservas criterio) {
    if (_criterioElegido == criterio) return;
    _criterioElegido = criterio;
    _notificar();
  }

  /// «Limpiar filtros» (M1): en web NO hay semilla local, así que vuelve al
  /// corte de pestaña CON consulta — especialidad, fechas custom y orden
  /// elegido vuelven a sus defaults (el default D3 de la pestaña manda).
  Future<void> limpiarFiltros() async {
    _especialidad = null;
    _desdeCustom = null;
    _hastaCustom = null;
    _ordenElegido = null;
    _criterioElegido = null;
    await _consultar(_filtroCompuesto());
  }

  /// Reintento del banner (F5): re-consulta con el filtro compuesto
  /// vigente (mismos parámetros de la query que falló). El refresco es
  /// DELIBERADO: aunque el filtro compuesto ya esté servido, SÍ consulta
  /// (D10 — el slot servido no frena la acción explícita del usuario).
  Future<void> reintentar() =>
      _consultar(_filtroCompuesto(), forzar: true);

  /// Fuerza una lectura nueva del listado tras un cambio externo, como la
  /// creación de una reserva. Si la pestaña aún no se montó, carga también
  /// el contexto que necesitan las tarjetas.
  Future<void> refrescar() async {
    if (_sinConsultar) {
      await cargar();
      return;
    }
    await _consultar(_filtroCompuesto(), forzar: true);
  }

  /// RF-09 — cancela una reserva (`DELETE /api/reservas/{id}`) y refresca
  /// la solapa activa.
  ///
  /// Contrato §5.5b: PROPAGA `ApiError` tal cual (RNF-09 — jamás se atrapa
  /// ni se re-traduce): el diálogo de confirmación muestra
  /// `error.mensajeDeBackend` en su banner interno y queda ABIERTO. Solo
  /// con el 204 del backend: aviso de éxito («La reserva fue cancelada.»)
  /// + refresco FORZADO de la solapa activa reusando el camino de
  /// `reintentar` (`forzar: true`, D10 — sin doble consulta ni maquinaria
  /// de cache nueva: `_consultar` ya limpia banners y recompuso el slot).
  ///
  /// El aviso se fija DESPUÉS del refresco porque la propia consulta lo
  /// resetea («se limpia en la próxima consulta»): así sobrevive justo a
  /// esta y muere en la siguiente acción del usuario.
  Future<void> cancelarReserva({required int reservaId}) async {
    await _repositorio.cancelarReserva(pacienteId, reservaId: reservaId);
    await reintentar();
    _avisoExito = textosActuales.pacReservaCancelada;
    _notificar();
  }

  /// Filtro compuesto del corte de pestaña (D2/D3 + D9): record
  /// `FiltroHistorialReservas` con la especialidad/fechas del usuario y el
  /// orden efectivo (elegido o default de la pestaña).
  ///
  /// El corte SIEMPRE viaja en la dirección de la pestaña: «Próximas»
  /// lleva `desde = hoy` (o un custom `desde` más adelante); «Pasadas»
  /// lleva `hasta = ayer` (o un custom `hasta` anterior). Así la pestaña
  /// jamás pídele al backend un rango imposible.
  FiltroHistorialReservas _filtroCompuesto() {
    final hoy = _ahora();
    final hoySolo = DateTime(hoy.year, hoy.month, hoy.day);
    final especialidad = _especialidad;
    final orden = ordenEfectivo;
    return switch (_solapa) {
      VistaReservas.proximas => (
        especialidadId: especialidad,
        desde: _desdeCustom != null && _desdeCustom!.isAfter(hoySolo)
            ? _desdeCustom
            : hoySolo,
        hasta: _hastaCustom,
        orden: orden,
      ),
      VistaReservas.pasadas => (
        especialidadId: especialidad,
        desde: _desdeCustom,
        hasta: _hastaCustom != null && _hastaCustom!.isBefore(hoySolo)
            ? _hastaCustom
            : hoySolo.subtract(const Duration(days: 1)),
        orden: orden,
      ),
    };
  }

  /// Consulta única al repo (F5 + guard H1). `cargando` arriba y banner
  /// limpio; si falla, la lista previa QUEDA (el banner va encima del
  /// contenido) y `cargando` baja SIEMPRE — pero solo si la época sigue
  /// vigente: una consulta huérfana no toca ni el spinner ni el banner.
  ///
  /// D10 — dedup del filtro compuesto servido (sin [forzar]): si la
  /// solapa activa ya devolvió (listo o error) EXACTAMENTE el filtro
  /// compuesto pedido, CERO llamadas: se restaura el estado servido (la
  /// lista/banner de esa solapa a su slot). Es la ruta de «volver a la
  /// solapa anterior» — el resultado quedó en memoria y no vuela. Una
  /// consulta en vuelo de OTRA composición queda huérfana (época
  /// adelante, mismo guard H1: ninguna página fantasma pisa el estado
  /// restaurado). [reintentar] pasa [forzar] y consulta SIEMPRE.
  ///
  /// [contexto]: carga de catálogo y turnos lanzada junto con esta consulta
  /// (desde [cargar]); se espera antes de armar el listado, que la necesita
  /// para los nombres.
  Future<void> _consultar(
    FiltroHistorialReservas filtro, {
    bool forzar = false,
    Future<void>? contexto,
  }) async {
    // Aviso de éxito de la cancelación (RF-09): toda consulta nueva lo
    // limpia («se limpia en la próxima consulta»).
    _avisoExito = null;
    final servido = _servidos[_solapa];
    if (!forzar && servido != null && servido.filtro == filtro) {
      // Token adelante: cualquier consulta en vuelo (composición ya
      // pedida pero de otro filtro) queda abandonada SIN notificar (H1).
      _epoca++;
      _reservas = servido.reservas;
      _error = servido.error;
      _cargando = false;
      _notificar();
      return;
    }
    // Token capturado ANTES del `await` (H1); la solapa bajo la que la
    // consulta embarcó fija SU slot al resolver (cambiarSolapa puede
    // derivar a otra pero incrementaría la época: esta respuesta queda
    // huérfana antes de escribir).
    final solapa = _solapa;
    final epoca = ++_epoca;
    bool vigente() => epoca == _epoca;
    _cargando = true;
    _error = null;
    _notificar();
    try {
      final historial = await _repositorio.historialReservasPaciente(
        pacienteId,
        filtros: filtro,
      );
      if (contexto != null) await contexto;
      if (!vigente()) return; // época abandonada: descartar SIN notificar
      // Sin re-segmentación ni re-sort (D2/D5): la lista del repo ya viene
      // con el corte y el orden que pidió la query.
      _reservas = List.unmodifiable(
        historial.map((reserva) => VistaReserva(
              reserva,
              turnos: _turnos,
              catalogo: _catalogo,
            )),
      );
      // Slot de la solapa: esta composición quedó SERVIDA (D10).
      _servidos[solapa] = (
        filtro: filtro,
        reservas: _reservas,
        error: null,
      );
    } on ApiError catch (errorDeApi) {
      if (!vigente()) return; // ni banner de una query ya abandonada
      _error = errorDeApi.mensajeDeBackend;
      // El slot también recuerda el error (D10: «listo o error» ya está
      // servido): la lista previa queda EN el slot junto al banner.
      _servidos[solapa] = (
        filtro: filtro,
        reservas: _reservas,
        error: _error,
      );
    } finally {
      if (vigente()) {
        _cargando = false;
        _notificar();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
