import 'package:flutter/material.dart';

import '../../../../data/repositories/reserva_repo.dart';
import '../../../../domain/logica_cancelacion.dart';
import '../../../../domain/models/catalogo_reserva.dart';
import '../../../../domain/models/disponibilidad.dart';
import '../../../../domain/models/reserva.dart';
import '../../../componentes/banner_mensaje.dart';
import '../../../estilos/app_theme.dart';
import '../../componentes/boton_cancelar_reserva.dart';
import '../../componentes/dialogo_cancelar_reserva.dart';
import '../componentes/tarjeta_consulta.dart';
import '../inicio/mis_reservas_movil_view_model.dart';
import '../presentacion_reserva.dart';
import 'filtros_reservas_movil.dart';
import '../../../../l10n/idioma_app.dart';

/// Índice de las solapas del panel (RF-10/11 completa, plan móvil 3).
enum _SolapaReservas { proximas, pasadas }

/// CUERPO del listado de reservas del paciente (RF-10/11 + RF-09), extraído
/// de `HojaReservas` (ETA 1 del plan móvil 10): widget reutilizable sin
/// cáscara modal — NO trae ni la cabecera «Mis reservas» ni el pie
/// «Reservar orden» (esos viven en la hoja, que delega aquí todo el
/// contenido; la futura pestaña «Reservas» también lo montará).
///
/// Contenido EXACTO de la hoja de siempre (cero regresión):
/// - Solapas `_SolapaReservas` (segmented pill): «Próximas» (RF-11, asc con
///   badge por fila) / «Pasadas» (RF-10), ambas con `FiltrosReservasMovil`.
/// - Banner de error de «Pasadas» (`_BannerErrorPasadas`) + «Reintentar».
/// - Estados vacíos: normal de cada solapa y vacío-filtrado con botón
///   «Limpiar filtros».
/// - `_listaDe` + `_pieCancelarReserva`: cancelación RF-09 con
///   `DialogoCancelarReserva` + `SnackBar` + spinner SOLO en la fila en
///   vuelo.
///
/// El VM (`MisReservasMovilViewModel`) vive y muere con el panel (antes con
/// la hoja): mismas semillas, misma firma de parámetros, mismas keys de
/// test congeladas — `filtros-pasadas-*` y
/// `reservas-boton-cancelar-MS<id>` NO cambian de nombre (regla del plan).
/// Desde la ETA 2 (plan móvil 10) la pestaña «Reservas» INYECTA su VM
/// autónomo (param [PanelReservas.modelo]): mismo cuerpo, mismo VM de
/// «Pasadas» (RF-10/RF-09), solo cambia quién es dueño del ciclo de vida.
class PanelReservas extends StatefulWidget {
  const PanelReservas({
    super.key,
    required this.reservas,
    required this.repositorio,
    required this.pacienteId,
    this.reservasPasadas = const [],
    this.contextoTurnos = const [],
    this.contextoCatalogo,
    this.modelo,
  });

  /// Reservas confirmadas a futuro (RF-11, asc por fecha — las calculó/el
  /// VM del portal).
  final List<VistaReserva> reservas;

  /// Semilla del historial (lo que el portal YA calculó, desc): arranco
  /// gratuito del RF-10 — sin filtros, la lista es esta sin tocar el repo.
  final List<VistaReserva> reservasPasadas;

  /// Repo compartido (la MISMA instancia del portal, plan Móvil 5 §4.2):
  /// consultas de filtros RF-10. El VM lo usa SOLO con filtros activos.
  final ReservaRepo repositorio;

  /// Paciente de la lectura (RN-08): `usuarioId` de sesión o demo; en HTTP
  /// el backend lo ignora (resuelve por token), en el mock alimenta.
  final String pacienteId;

  /// Contexto de nombres del portal (turnos de la agenda del mismo repo).
  final List<TurnoReservable> contextoTurnos;

  /// Catálogo del mismo repo (null ⇒ fallbacks «`#<id>`»; el dropdown de
  /// especialidad de la barra queda deshabilitado sin catálogo).
  final CatalogoReserva? contextoCatalogo;

  /// VM de «Pasadas» INYECTADO por la vista dueña (pestaña «Reservas», ETA
  /// 2 del plan móvil 10): el modo autónomo de `MisReservasMovilViewModel`
  /// (decisión 4 de §5) calcula su propia semilla leyendo DIRECTO del repo
  /// (`montar()`), así que la vista pasa SU instancia y el panel la usa
  /// TAL CUAL (con `recargoProximas` ya arriba, la solapa «Próximas»
  /// muestra `vm.proximas` de la lectura autónoma). El panel NO es dueño
  /// del ciclo de vida del VM inyectado (no lo despacha en `dispose`).
  /// La HOJA (y los tests de siempre) no lo pasan: el panel construye el
  /// VM semilla-based de siempre con los parámetros de arriba y SÍ lo
  /// despacha al morir. El VM inyectado debe ser estable durante toda la
  /// vida del panel (la vista dueña lo crea en su `initState`).
  final MisReservasMovilViewModel? modelo;

  @override
  State<PanelReservas> createState() => _PanelReservasState();
}

class _PanelReservasState extends State<PanelReservas> {
  _SolapaReservas _solapa = _SolapaReservas.proximas;

  /// VM de «Pasadas» (RF-10 §5.3): el INYECTADO por la vista dueña
  /// (pestaña «Reservas», modo autónomo — [PanelReservas.modelo]) o el
  /// PROPIO, montado con la semilla del portal y el repo/contexto
  /// compartidos (hoja/portal: sin filtros NUNCA toca el repo, cero HTTP
  /// al abrir la hoja). `late final` + lazy: con VM inyectado el propio
  /// jamás se construye.
  late final MisReservasMovilViewModel _modeloPasadas =
      widget.modelo ??
      MisReservasMovilViewModel(
        repositorio: widget.repositorio,
        pacienteId: widget.pacienteId,
        semillaPasadas: widget.reservasPasadas,
        contextoTurnos: widget.contextoTurnos,
        contextoCatalogo: widget.contextoCatalogo,
      );

  /// Borrar filtros desde el estado vacío filtrado (mismo camino que la
  /// barra: `vm.limpiarFiltros` — vuelve a semilla SIN consulta). Key
  /// congelada del plan móvil 5 (va tal cual desde la hoja al panel).
  static const _claveLimpiarVacio = Key('filtros-pasadas-limpiar-vacio');

  /// Botón «Limpiar filtros» del estado vacío filtrado de «Próximas».
  static const _claveLimpiarVacioProximas = Key(
    'filtros-proximas-limpiar-vacio',
  );

  @override
  void dispose() {
    // Solo el VM PROPIO muere con el panel: el inyectado es de la vista
    // dueña (pestaña «Reservas»), que lo crea y lo despacha.
    if (widget.modelo == null) _modeloPasadas.dispose();
    super.dispose();
  }

  /// Fix visual móvil (listado de reservas): las solapas quedan FIJAS
  /// arriba y el CUERPO de cada solapa (filtros + banner + lista) es un
  /// `CustomScrollView` — TODA la vista scrollea: los filtros NO están
  /// clavados (antes tapaban más de media pantalla a 320/375px); se
  /// esconden pasivamente al scrollear y el listado ocupa el resto.
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Solapas Próximas / Pasadas (RF-10/11 del plan móvil 3).
        _solapasReservas(),
        const SizedBox(height: AppTheme.espacioMd),
        Flexible(
          fit: FlexFit.loose,
          child: _solapa == _SolapaReservas.proximas
              ? _contenidoProximas()
              : _contenidoPasadas(),
        ),
      ],
    );
  }

  /// Solapa «Próximas» (RF-11) — el listado asc por fecha (la lista del
  /// repo ya viene asc; se re-ordena por robustez para cualquier inyección
  /// de tests) con badge por fila y el pie de cancelación RF-09 (§6 M3).
  /// `ListenableBuilder` sobre el VM: hasta la PRIMERA cancelación la
  /// solapa es la semilla del portal (apertura gratuita §7.2 — sin HTTP,
  /// [MisReservasMovilViewModel.recargoProximas] false); tras cancelar,
  /// la recarga del VM alimenta la lista en SIEMPRE — incluso si la
  /// recarga trae lista vacía, que muestra el estado vacío NORMAL de la
  /// solapa y NUNCA vuelve a la semilla stale (hallazgo revisión #2:
  /// una reserva ya cancelada jamás se vería activa) — y
  /// `cancelando`/`reservaCancelandoId` ponen el spinner SOLO en la fila
  /// en vuelo.
  Widget _contenidoProximas() {
    final vm = _modeloPasadas;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final List<VistaReserva> proximas;
        if (vm.recargoProximas) {
          // Recarga del RF-09 terminó (EXITOSA, así que `recargoProximas`
          // true): el orden ENTREGADO se confía (asc, cero re-sort — igual
          // que «Pasadas», §4.2). Vacía ⇒ estado vacío normal, NUNCA la
          // semilla del portal (hallazgo revisión #2).
          proximas = [...vm.proximas];
        } else {
          // Nunca hubo recarga: semilla del portal, asc (mismo re-sort
          // idempotente de antes).
          proximas =
              ([...widget.reservas]
                ..sort((a, b) => a.reserva.fecha.compareTo(b.reserva.fecha)));
        }
        final visibles = vm.proximasVisibles(proximas);
        final hoy = DateTime.now();
        // Todo el cuerpo scrollea (fix visual móvil): la barra de filtros
        // es un sliver más y se esconde pasivamente al scrollear.
        return CustomScrollView(
          slivers: [
            // Misma barra que «Pasadas», pero LOCAL: filtra y ordena la
            // lista de próximas ya cargada (sin consulta al repo).
            SliverToBoxAdapter(
              child: FiltrosReservasMovil(
                filtros: vm.filtrosProximas,
                criterio: vm.criterioProximas,
                direccion: vm.direccionProximas,
                opcionesEspecialidad: vm.opcionesEspecialidad,
                hayFiltrosActivos: vm.hayFiltrosProximasActivos,
                onAplicar: (filtros) async =>
                    vm.aplicarFiltrosProximas(filtros),
                onCriterio: vm.cambiarCriterioProximas,
                onLimpiar: () async => vm.limpiarFiltrosProximas(),
                primeraFecha: DateTime(hoy.year, hoy.month, hoy.day),
              ),
            ),
            const SliverToBoxAdapter(
              child: SizedBox(height: AppTheme.espacioMd),
            ),
            if (visibles.isEmpty)
              SliverToBoxAdapter(
                child: proximas.isEmpty
                    ? _estadoVacioProximas()
                    : _estadoVacioFiltrado(
                        claveLimpiar: _claveLimpiarVacioProximas,
                        onLimpiar: () async => vm.limpiarFiltrosProximas(),
                      ),
              )
            else
              _listaDe(visibles, etiquetaEstadoDe: _etiquetaProximas),
          ],
        );
      },
    );
  }

  /// Etiqueta del badge POR FILA de «Próximas» (§7.2/D2 — hallazgo
  /// revisión #1): la recarga del RF-09 trae el estado REAL del backend,
  /// así que una fila CANCELADO muestra «Cancelada» (el estado es SOLO
  /// badge: la fila futura SIGUE en Próximas); la SEMILLA del portal (que
  /// por definición llega toda RESERVADO y sin estado fresco) mantiene el
  /// literal «Consulta agendada» de siempre.
  String _etiquetaProximas(VistaReserva vista) =>
      vista.reserva.estado == EstadoReserva.CANCELADO
          ? vista.etiquetaEstado
          : textosActuales.pacConsultaAgendada;

  /// Solapa «Pasadas» (RF-10 con filtros, plan Móvil 5 §6 M3):
  /// `ListenableBuilder` sobre [MisReservasMovilViewModel]. La barra de
  /// filtros (`FiltrosReservasMovil`) queda ENCIMA del contenido (es hijo de la
  /// hoja, mismo maxWidth 414px) y el banner de error (F5/F6) encima del
  /// contenido — la lista previa NO se descarta al fallar. El orden de la
  /// lista es el ENTREGADO por el repo/contrato (el re-sort viejo murió
  /// con el plan 5: la semilla ya llega desc y el filtrado ya llega
  /// ordenado — se confía en el contrato, §4.2).
  Widget _contenidoPasadas() {
    return ListenableBuilder(
      listenable: _modeloPasadas,
      builder: (context, _) {
        final vm = _modeloPasadas;
        // Todo el cuerpo scrollea (fix visual móvil): la barra de filtros,
        // el banner y la lista viven en UN mismo `CustomScrollView` —
        // scrolleando se ven más reservas y los filtros se esconden solos.
        return CustomScrollView(
          slivers: [
            // Barra de filtros: dropdown de especialidad, rango de fechas,
            // orden (mini-pills) y limpiar — según el estado del VM.
            SliverToBoxAdapter(
              child: FiltrosReservasMovil(
                filtros: vm.filtros,
                criterio: vm.criterioPasadas,
                direccion: vm.direccionPasadas,
                opcionesEspecialidad: vm.opcionesEspecialidad,
                hayFiltrosActivos: vm.hayFiltrosActivos,
                onAplicar: vm.aplicarFiltros,
                onCriterio: vm.cambiarCriterioPasadas,
                onLimpiar: vm.limpiarFiltros,
              ),
            ),
            const SliverToBoxAdapter(
              child: SizedBox(height: AppTheme.espacioMd),
            ),
            // Contrato error/lista (F5/F6): el banner se muestra ENCIMA del
            // contenido y NO lo reemplaza.
            if (vm.error case final mensaje?) ...[
              SliverToBoxAdapter(
                child: _BannerErrorPasadas(
                  mensaje: mensaje,
                  onReintentar: () async {
                    await vm.reintentar();
                  },
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppTheme.espacioMd),
              ),
            ],
            // Progreso SOLO durante la consulta con filtros activos (§5.3);
            // la apertura y el limpiado son locales y nunca muestran carga.
            if (vm.cargando)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: AppTheme.espacioMd),
                  child: LinearProgressIndicator(),
                ),
              ),
            // Estados vacíos (normal y filtrado) y lista, TODOS como
            // slivers del mismo scroll: cero RenderFlex overflow a 320px
            // de alto chico (AGENTS regla 5) y lazy con [SliverList].
            if (vm.pasadas.isEmpty)
              SliverToBoxAdapter(child: _estadoVacioPasadas(vm.hayFiltrosActivos))
            else
              _listaDe(
                vm.pasadas,
                // RF-10 pasadas = "realizada" (badge verde del token
                // textoInsigniaConsulta, sin hardcodear) — FIJO para
                // todas las filas.
                etiquetaEstadoDe: (_) => textosActuales.pacConsultaRealizada,
              ),
          ],
        );
      },
    );
  }

  /// Lista de consultas compartida entre solapas (TarjetaConsulta con el
  /// badge de estado y separación `espacioLg - 4` del mockup). RF-09 (plan
  /// móvil 9 §6 M3): cada fila lleva el pie `BotonCancelarReserva` con su
  /// key congelada (`reservas-boton-cancelar-MS<id>`) — en «Próximas» el
  /// botón activo abre el `DialogoCancelarReserva`; en «Pasadas» siempre
  /// sale GRIS (la segmentación F4 nunca incluye una reserva cancelable)
  /// y responde con el motivo.
  ///
  /// El badge es POR FILA ([etiquetaEstadoDe]): las solapas deciden —
  /// «Próximas» evalúa el estado real de la fila (hallazgo revisión #1,
  /// §7.2/D2) y «Pasadas» mantiene su literal fijo.
  ///
  /// Fix visual móvil: antes era un `ListView(shrinkWrap)` dentro de un
  /// `Flexible` (la lista scrolleaba sola, con los filtros clavados
  /// encima); ahora devuelve un SLIVER de [SliverList] para vivir dentro
  /// del `CustomScrollView` de la solapa — lazy igual que antes y las
  /// filas conservan las mismas keys.
  Widget _listaDe(
    List<VistaReserva> vistas, {
    required String Function(VistaReserva vista) etiquetaEstadoDe,
  }) => SliverList(
        delegate: SliverChildListDelegate([
          for (final (indice, vista) in vistas.indexed)
            Padding(
              padding: EdgeInsets.only(
                bottom: indice == vistas.length - 1 ? 0 : AppTheme.espacioLg - 4,
              ),
              child: TarjetaConsulta(
                // Key de fila con el prefijo histórico (nada depende de ella:
                // congelada por mínima intervención — la cáscara delega al
                // panel SIN renombrar nada).
                key: ValueKey('hoja-${vista.codigo}'),
                fecha: vista.reserva.fecha,
                especialidad: vista.especialidad,
                etiquetaEstado: etiquetaEstadoDe(vista),
                lugar: vista.lugar,
                pie: _pieCancelarReserva(vista, _modeloPasadas),
              ),
            ),
        ]),
      );

  /// Pie de cancelación de UNA fila (RF-09, §6 M3): precheck de
  /// presentación `evaluarCancelacion` (solo presentación — el backend
  /// árbitro es el 409, §5.2) + spinner SOLO en la fila en vuelo
  /// (`cancelando` + `reservaCancelandoId` del VM) o el
  /// `BotonCancelarReserva` con su key congelada.
  Widget _pieCancelarReserva(
    VistaReserva vista,
    MisReservasMovilViewModel vm,
  ) {
    final id = vista.reserva.id;
    final evaluacion = evaluarCancelacion(vista.reserva);
    final Widget contenido;
    if (vm.cancelando && vm.reservaCancelandoId == id) {
      contenido = const SizedBox(
        height: AppTheme.altoTapMinimo,
        child: Align(
          alignment: Alignment.centerLeft,
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    } else {
      contenido = BotonCancelarReserva(
        key: ValueKey('reservas-boton-cancelar-MS$id'),
        permitida: evaluacion.permitida,
        motivo: evaluacion.motivo,
        onCancelar: () => _confirmarCancelacion(vista, vm),
      );
    }
    return contenido;
  }

  /// Confirmación RF-09 (§6 M3): `DialogoCancelarReserva` con el detalle
  /// de la fila; su callback PROPAGA `ApiError` (el banner interno del
  /// diálogo lo muestra tal cual, RNF-09) y el VM recarga «Próximas» en
  /// el éxito. Tras el pop exitoso (`SnackBar` de éxito «La reserva fue
  /// cancelada.», §5.7) → patrón de la casa. El flag se
  /// fija SOLO si el VM terminó sin lanzar: «Volver» y los errores no
  /// muestran el feedback.
  Future<void> _confirmarCancelacion(
    VistaReserva vista,
    MisReservasMovilViewModel vm,
  ) async {
    var cancelada = false;
    await DialogoCancelarReserva.mostrar(
      context,
      tituloDetalle: _detalleFila(vista),
      onConfirmar: () async {
        await vm.cancelarReserva(reservaId: vista.reserva.id);
        cancelada = true;
      },
    );
    if (!cancelada || !mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(textosActuales.pacReservaCancelada)),
    );
  }

  /// Detalle es-UY de la fila para el diálogo: lo compone la presentación
  /// (`VistaReserva`, cero datos hardcodeados — regla 1 AGENTS.md).
  String _detalleFila(VistaReserva vista) =>
      '${TarjetaConsulta.formatearFechaLarga(vista.reserva.fecha)} · '
      '${vista.especialidad} · ${vista.lugar}';

  /// Selector de solapas (segmented pill): contenedor `fondoControl` con
  /// dos botones de radio `radioCampo`; la activa lleva `superficie` +
  /// `textoPestanaActiva` (tokens de casa), la inactiva queda tenue.
  Widget _solapasReservas() {
    Widget solapa(String etiqueta, _SolapaReservas valor) {
      final activa = _solapa == valor;
      return Expanded(
        child: InkWell(
          onTap: () => setState(() => _solapa = valor),
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: AppTheme.espacioSm + 2),
            decoration: BoxDecoration(
              color: activa ? AppTheme.paleta(context).superficie : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radioCampo),
            ),
            alignment: Alignment.center,
            child: Text(
              etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: activa
                  ? AppTheme.estiloConPaleta(
                      context,
                      AppTheme.textoPestanaActiva,
                    )
                  : AppTheme.textoPestanaInactiva,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioXs),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).fondoControl,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Row(
        children: [
          solapa(textosActuales.pacProximas, _SolapaReservas.proximas),
          solapa(textosActuales.pacPasadas, _SolapaReservas.pasadas),
        ],
      ),
    );
  }

  /// Estado vacío de «Próximas» (texto del plan 0).
  Widget _estadoVacioProximas() => _cajaEstadoVacio(
    textosActuales.pacSinConsultasAgendadas,
  );

  /// Estados vacíos de «Pasadas» DIFERENCIADOS (§6 M3): sin filtros, el
  /// texto del historial; con filtros activos, «No hay reservas con esos
  /// filtros.» + botón «Limpiar filtros» (mismo camino `vm.limpiarFiltros`,
  /// vuelve a semilla SIN consulta).
  Widget _estadoVacioPasadas(bool conFiltros) {
    if (!conFiltros) {
      return _cajaEstadoVacio(textosActuales.pacSinConsultasPasadas);
    }
    return _estadoVacioFiltrado(
      claveLimpiar: _claveLimpiarVacio,
      onLimpiar: _modeloPasadas.limpiarFiltros,
    );
  }

  /// Vacío con filtros activos (ambas solapas): «No hay reservas con esos
  /// filtros.» + botón «Limpiar filtros» de la solapa.
  Widget _estadoVacioFiltrado({
    required Key claveLimpiar,
    required Future<void> Function() onLimpiar,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioLg),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            textosActuales.pacSinReservasFiltros,
            textAlign: TextAlign.center,
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.textoEstadoVacioMovil,
            ),
          ),
          const SizedBox(height: AppTheme.espacioMd),
          Center(
            child: OutlinedButton.icon(
              key: claveLimpiar,
              icon: const Icon(Icons.filter_alt_off),
              label: Text(FiltrosReservasMovil.textoLimpiar),
              onPressed: () async {
                await onLimpiar();
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Caja centrada del mockup (`.inicio-vacio`) con el texto dado.
  Widget _cajaEstadoVacio(String texto) => Container(
    padding: const EdgeInsets.all(AppTheme.espacioLg),
    decoration: BoxDecoration(
      color: AppTheme.paleta(context).superficie,
      borderRadius: BorderRadius.circular(AppTheme.radio),
      border: Border.all(color: AppTheme.paleta(context).borde),
    ),
    alignment: Alignment.center,
    child: Text(
      texto,
      textAlign: TextAlign.center,
      style: AppTheme.estiloConPaleta(context, AppTheme.textoEstadoVacioMovil),
    ),
  );
}

/// Banner del estado error() de «Pasadas» (patrón F5/F6, historia clínica
/// móvil): `BannerMensaje` de error con el `mensajeDeBackend` tal cual
/// (RNF-09 — jamás reempaquetar) y acción "Reintentar" debajo →
/// `vm.reintentar` (misma query que falló, §5.3).
class _BannerErrorPasadas extends StatelessWidget {
  const _BannerErrorPasadas({required this.mensaje, required this.onReintentar});

  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BannerMensaje(tipo: TipoBanner.error, texto: mensaje),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onReintentar,
            icon: const Icon(Icons.refresh),
            label: Text(textosActuales.comunReintentar),
          ),
        ),
      ],
    );
  }
}
