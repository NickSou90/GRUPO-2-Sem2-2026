import 'package:flutter/foundation.dart';

import '../../../../data/repositories/crear_reserva_repo.dart';
import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../data/repositories/reserva_repo.dart';
import '../../../../data/services/api_error.dart';
import '../../../../data/services/pedido_anticipado.dart';
import '../../../../domain/models/anuncio.dart';
import '../../../../domain/models/catalogo_reserva.dart';
import '../../../../domain/models/disponibilidad.dart';
import '../../../../domain/models/reserva.dart';
import '../../../compartidas/novedades/novedades_view_model.dart';
import '../presentacion_reserva.dart';

/// Estado del portal móvil del paciente (plan móvil 0 §5.4/§5.6, M1.4 del
/// plan Móvil 4):
///
/// - Reservas: lectura unificada `obtenerReservasPaciente` (RF-10) del
///   `ReservaRepo` por constructor — sin inyección el fallback es la
///   fábrica `crearReservaRepo()` (único punto de composición del repo:
///   HTTP decorado con el cache del catálogo — plan-movil-7). Del
///   historial el portal solo necesita las PRÓXIMAS (corte F4: fecha de
///   hoy o posterior con estado RESERVADO, asc por fecha — el más
///   cercano primero es la «próxima consulta»). DESDE EL PLAN MÓVIL 10
///   (ETA 4) el portal ya NO pre-segmenta pasadas: la hoja modal murió
///   (§4.3 del plan) y quien muestra el historial completo es la
///   pestaña «Reservas» con SU VM autónomo
///   (`MisReservasMovilViewModel.autonomo`), que corre SU propio corte
///   F4 sobre el mismo repo — cero pre-cálculo heredado.
/// - Novedades: reusa el `NovedadesViewModel` COMPARTIDO de la app (no hay
///   repo nuevo de novedades) y queda sincronizado con sus cambios vía
///   listener. Sin datos reales no inventa novedades (lista vacía). El
///   portal móvil ya no las muestra (viven en la pestaña «Novedades»).
/// - Paciente: [pacienteId] llega por constructor desde el shell (RN-08,
///   fase de conexión): con sesión real es el `usuarioId` de la sesión; en
///   modo HTTP el backend lo IGNORA (el GET /api/reservas resuelve al
///   paciente autenticado por token) y el parámetro solo alimenta al
///   demo/mock — default `pacienteDemoId` cuando no hay sesión (tests).
/// - Los nombres (especialidad/consultorio/médico) no son de dominio (la
///   `Reserva` web solo trae ids): se resuelven POR CONTEXTO con el
///   helper de presentación `VistaReserva` y el catálogo + turnos del MISMO
///   repo (`cargarCatalogo`/`listarTurnosHabilitados`), como la web.
class InicioPacienteMovilViewModel extends ChangeNotifier {
  InicioPacienteMovilViewModel({
    ReservaRepo? repositorio,
    NovedadesViewModel? novedades,
    this.pacienteId = pacienteDemoId,
    DateTime Function()? ahora,
  }) : _repositorio = repositorio ?? crearReservaRepo(),
       _modeloNovedades = novedades,
       _ahora = ahora ?? DateTime.now {
    _modeloNovedades?.addListener(_alCambiarNovedades);
  }

  final ReservaRepo _repositorio;
  final NovedadesViewModel? _modeloNovedades;

  /// Reloj de la segmentación próximas/pasadas. Inyectable para que tests
  /// y demos sean deterministas (el mock ya fija su reloj: si la segmentación
  /// usara `DateTime.now()` real, una fecha fija del demo deja de ser
  /// «próxima» cuando el día real la alcanza — bug visto en el e2e del
  /// portal el 6/11/2026). Mismo patrón de reloj inyectable de
  /// `ReservaRepoHttp`).
  final DateTime Function() _ahora;

  /// Paciente de la lectura (RN-08): `usuarioId` de la sesión real cuando
  /// el shell lo pasa; default demo (`pacienteDemoId`) sin sesión. En HTTP
  /// el backend lo ignora (resuelve por token) — solo alimenta al mock.
  final String pacienteId;

  bool _cargando = true;
  bool _cargadoUnaVez = false;

  /// Sube en cada [reiniciar]: una carga que empezó antes descarta su
  /// resultado en vez de pisar el estado de la sesión nueva.
  int _generacion = 0;
  List<VistaReserva> _proximas = const [];
  List<VistaReserva> _pasadas = const [];
  List<TurnoReservable> _turnos = const [];
  CatalogoReserva? _catalogo;
  bool _disposed = false;

  /// true mientras no respondió el repo (mock: casi instantáneo).
  bool get cargando => _cargando;

  /// Reservas confirmadas a futuro del paciente, asc por fecha
  /// (presentación con nombres por contexto del catálogo/turnos).
  ///
  ///Consumidor: el panel de escritorio (`InicioPacienteView`) muestra el
  /// total en el indicador «Reservas Próximas». La pestaña «Reservas»
  /// NO depende de acá: sigue con su VM autónomo (`MisReservasMovilViewModel`).
  List<VistaReserva> get reservasProximas => List.unmodifiable(_proximas);

  /// Historial (fecha vencida u otro estado), desc por fecha.
  ///
  /// Consumidor: el panel de escritorio suma próximas + pasadas para el
  /// indicador «Órdenes Emitidas» (estado EMITIDO, siempre en este lado).
  List<VistaReserva> get reservasPasadas => List.unmodifiable(_pasadas);

  /// La consulta más próxima (nada si no hay reservas a futuro).
  ///
  /// ÚNICO consumidor del corte próximas de la TARJETA «Tu próxima
  /// consulta» (decisión ETA 4 del plan móvil 10): la hoja modal «Mis
  /// reservas» murió y el historial con filtros vive en la pestaña
  /// «Reservas» con SU VM autónomo (`MisReservasMovilViewModel.autonomo`).
  /// Los getters `reservasProximas`/`reservasPasadas` VUELVEN a ser
  /// públicos porque ahora tienen un consumidor real fuera de la hoja:
  /// los indicadores del panel de escritorio (rama Frontend).
  VistaReserva? get proximaConsulta =>
      _proximas.isEmpty ? null : _proximas.first;

  /// Turnos de la agenda ya cargados por la carga del portal (LECTURA
  /// pública del contexto de nombres — RF-10, plan Móvil 5 §4.2): antes era
  /// el contexto que la hoja usaba para resolver nombres sin segunda carga
  /// del catálogo; con la hoja muerta (ETA 4) queda como lectura pública
  /// del contexto de la presentación (`vistaDe`) — el mismo que ya usan
  /// interno «próxima consulta» y que un futuro consumidor del portal
  /// podría reusar sin duplicar la carga.
  List<TurnoReservable> get turnos => List.unmodifiable(_turnos);

  /// Catálogo ya cargado del MISMO repo (lectura pública del contexto de
  /// nombres, §4.2 — mismo destino que [turnos] tras morir la hoja). null ⇒
  /// sin contexto: los nombres caen a los fallbacks «`#<id>`» de
  /// `VistaReserva` (nada hardcodeado).
  CatalogoReserva? get catalogo => _catalogo;

  /// Vista de presentación con el contexto ya cargado (portal).
  VistaReserva vistaDe(Reserva reserva) =>
      VistaReserva(reserva, turnos: _turnos, catalogo: _catalogo);

  /// Las 2 novedades más recientes del modelo compartido. Sin modelo o con
  /// la cartelera vacía la lista queda vacía: el portal muestra su estado
  /// vacío o de error en vez de novedades inventadas.
  List<Anuncio> get novedadesRecientes {
    final delModelo = _modeloNovedades?.novedades ?? const <Anuncio>[];
    final ordenadas = [...delModelo]
      ..sort((a, b) {
        // más reciente primero; empate: id mayor primero (lo último creado).
        final porFecha = b.fechaPublicacion.compareTo(a.fechaPublicacion);
        return porFecha != 0 ? porFecha : b.id.compareTo(a.id);
      });
    return List.unmodifiable(ordenadas.take(2));
  }

  /// Avisa a los oyentes solo si el VM sigue vivo: la carga puede resolver
  /// después de un `dispose()` (cuando el repo pase a HTTP, plan 2, el
  /// `Future` puede terminar tarde) y `notifyListeners` post-dispose
  /// crashea con "A ChangeNotifier was used after being disposed".
  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  /// Entrada del MONTAJE de la vista de ESCRITORIO (D10-portal del plan
  /// web, mismo patrón de `ReservasViewModel`). El shell (`crearRutasPaciente`)
  /// construye la ÚNICA instancia del VM con vida del router y la vista
  /// de escritorio lo recibe INYECTADO: en cada `initState` llama
  /// [montar] en vez de construir su propio VM.
  ///
  /// Semántica de PRIMERA VEZ:
  ///   * si el VM NUNCA terminó una [cargar] → la dispara (la lectura del
  ///     historial se consulta UNA vez);
  ///   * si YA consultó una vez (con datos, con resultado vacío e incluso
  ///     con `ApiError` asimilado) → NO OPERA: ni reconsulta ni notifica —
  ///     el estado de la tarjeta «Próxima consulta» quedó servido en el
  ///     shell y volver al portal remonta la tarjeta con sus datos,
  ///     badge y CTA intactos (0 llamadas nuevas).
  ///
  /// La cara MÓVIL no cambia: el portal móvil sigue montando su PROPIO VM
  /// (constructor en `InicioPacienteMovilView`) con la entrada [cargar]
  /// directa de siempre — acá solo gana la entrada de montaje compartida
  /// que usa el escritorio (la extracción del VM fuera de `movil/` sigue
  /// siendo la deuda §9.3 del plan web).
  Future<void> montar() {
    if (_cargadoUnaVez) return Future<void>.value();
    return cargar();
  }

  /// Carga única del portal (historial + contexto de la presentación).
  ///
  /// Ambas lecturas están guardadas: el `on ApiError catch` es el patrón de
  /// la app (RNF-09). El historial (RF-10, ESENCIAL) degrada a estados
  /// vacíos sin romper el portal; el contexto de nombres (accesorio) cae a
  /// los fallbacks «`#<id>`» de `VistaReserva` — mismos criterios, mismos
  /// sinónimos de severidad. Con el catch asimilado, `cargando=false` y la
  /// segmentación corren SIEMPRE (un ApiError ya no cuelga el spinner ni
  /// propaga el error fuera de `cargar()`). Al TERMINAR (siempre: también
  /// tras un `ApiError` asimilado) marca la consulta como hecha —
  /// `_cargadoUnaVez`, el flag que frena los remontajes de `montar()`
  /// (D10-portal).
  Future<void> cargar() async {
    final generacion = _generacion;
    _cargando = true;
    _notificar();
    // Los tres pedidos son independientes: se lanzan juntos y se esperan
    // en el mismo orden de antes (ver pedidoAnticipado).
    final pedidoHistorial = pedidoAnticipado(
      () => _repositorio.obtenerReservasPaciente(pacienteId),
    );
    final pedidoCatalogo = pedidoAnticipado(
      () => _repositorio.cargarCatalogo(),
    );
    final pedidoTurnos = pedidoAnticipado(
      () => _repositorio.listarTurnosHabilitados(),
    );
    var historial = const <Reserva>[];
    try {
      historial = await pedidoHistorial;
    } on ApiError catch (_) {
      // Sin historial (401/403/5xx/conexión): columnas de próximas/pasadas
      // con sus estados vacíos del mockup.
      historial = const <Reserva>[];
    }
    try {
      // Contexto para las presentaciones (nombres del catálogo + turnos).
      _catalogo = await pedidoCatalogo;
      _turnos = await pedidoTurnos;
    } on ApiError catch (_) {
      // El contexto es ACCESORIO de la presentación: sin él la vista cae a
      // los fallbacks `#<id>` en vez de romper el portal (deuda de error de
      // portal específica de la fase de conexión).
    }
    if (generacion != _generacion) return; // de una sesión anterior
    _segmentar(historial);
    _cargando = false;
    _cargadoUnaVez = true;
    _notificar();
  }

  /// Vuelve al estado de recién creado. Lo llama el shell cuando cambia la
  /// sesión: el VM vive con el router y, sin esto, el siguiente usuario
  /// vería el resumen de la sesión anterior. El próximo [montar] consulta.
  void reiniciar() {
    _generacion++;
    _cargando = true;
    _cargadoUnaVez = false;
    _proximas = const [];
    _pasadas = const [];
    _turnos = const [];
    _catalogo = null;
    _notificar();
  }

  /// Recarga el resumen después de un cambio externo, como crear una reserva.
  Future<void> refrescar() => cargar();

  /// Separa próximas/pasadas por FECHA+ESTADO (RF-10/11) y las ordena
  /// (próximas asc; pasadas desc).
  ///
  /// El lado «próximas» es el complemento exacto del helper público
  /// `pasadasDelHistorial` (plan Móvil 6 §5.2): RESERVADO ∧ fecha ≥ hoy,
  /// asc por fecha (el más cercano primero es la «próxima consulta»).
  ///
  /// El lado «pasadas» DELEGA en `pasadasDelHistorial` (mismo predicado,
  /// misma comparación de fecha) con re-orden desc de presentación.
  ///
  /// Con la ETA 4 del plan móvil 10 el portal ya NO pre-calcula semillas
  /// para la pestaña «Reservas» (VM autónomo); la segmentación completa
  /// existe para la TARJETA «próxima consulta» y para los indicadores del
  /// panel de escritorio (rama Frontend: próximas/órdenes emitidas).
  void _segmentar(List<Reserva> historial) {
    final hoy = _ahora();
    final hoySolo = DateTime(hoy.year, hoy.month, hoy.day);
    final proximas = <Reserva>[];
    for (final reserva in historial) {
      final vencida = reserva.fecha.isBefore(hoySolo);
      if (reserva.estado == EstadoReserva.RESERVADO && !vencida) {
        proximas.add(reserva);
      }
    }
    // El histórico del repo viene recientes PRIMERO (desc): reordeno el
    // segmento para la presentación (asc — el más cercano primero es la
    // «próxima consulta»).
    _proximas = List.unmodifiable(
      proximas.map(vistaDe).toList()
        ..sort((a, b) => a.reserva.fecha.compareTo(b.reserva.fecha)),
    );
    _pasadas = List.unmodifiable(
      pasadasDelHistorial(
        historial: historial,
        turnos: _turnos,
        catalogo: _catalogo,
      )..sort((a, b) => b.reserva.fecha.compareTo(a.reserva.fecha)),
    );
  }

  void _alCambiarNovedades() => _notificar();

  @override
  void dispose() {
    _disposed = true;
    _modeloNovedades?.removeListener(_alCambiarNovedades);
    super.dispose();
  }
}
