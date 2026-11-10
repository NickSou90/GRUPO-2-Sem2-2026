import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/reserva_repo.dart';
import '../../../../domain/logica_cancelacion.dart';
import '../../../../domain/models/catalogo_reserva.dart';
import '../../../../domain/models/disponibilidad.dart';
import '../../../../domain/models/reserva.dart';
import '../../../../routing/navegacion_movil.dart';
import '../../../../routing/ruta_app.dart';
import '../../../componentes/banner_mensaje.dart';
import '../../../estilos/app_theme.dart';
import '../../componentes/boton_cancelar_reserva.dart';
import '../../componentes/dialogo_cancelar_reserva.dart';
import '../componentes/tarjeta_consulta.dart';
import '../presentacion_reserva.dart';
import 'filtros_pasadas.dart';
import 'mis_reservas_movil_view_model.dart';

/// Índice de las solapas de la hoja (RF-10/11 completa, plan móvil 3).
enum _SolapaReservas { proximas, pasadas }

/// Abre la hoja inferior "Mis reservas" (M5.4 del plan móvil 0, evolucionada
/// por los planes móviles 3 y 5): versión completa con dos solapas —
/// "Próximas" (RF-11) y "Pasadas" (RF-10 con FILTROS, plan Móvil 5 §4.2) —,
/// botón "Reservar orden" en el pie y ancho máx.
/// `AppTheme.anchoTarjetaAuthMovil` (414px), igual que la tarjeta auth.
///
/// Firma (RF-10, plan Móvil 5 §4.2): [reservas] (futuras) y
/// [reservasPasadas] (semilla del historial) PLUS [repositorio] +
/// [pacienteId] (RN-08) — la solapa "Pasadas" monta un
/// `MisReservasMovilViewModel` con esa semilla y ESE repo: abrir la hoja
/// sigue siendo GRATUITO (cero HTTP; §7.2) y solo aplicar filtros consulta
/// `historialReservasPaciente`. [contextoTurnos]/[contextoCatalogo] son el
/// contexto de nombres ya cargado por el portal (sin segunda carga del
/// catálogo); sin ellos los nombres caen a los fallbacks «`#<id>`» de
/// `VistaReserva` (regla 1 de AGENTS.md).
void mostrarHojaReservas(
  BuildContext context, {
  required List<VistaReserva> reservas,
  List<VistaReserva>? reservasPasadas,
  required ReservaRepo repositorio,
  required String pacienteId,
  List<TurnoReservable>? contextoTurnos,
  CatalogoReserva? contextoCatalogo,
}) {
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (_) => HojaReservas(
      reservas: reservas,
      reservasPasadas: reservasPasadas ?? const [],
      repositorio: repositorio,
      pacienteId: pacienteId,
      contextoTurnos: contextoTurnos ?? const [],
      contextoCatalogo: contextoCatalogo,
    ),
  );
}

/// Contenido de la hoja "Mis reservas" (RF-10/11): el VM de «Pasadas»
/// (`MisReservasMovilViewModel`, §5.3) vive y muere con la hoja.
class HojaReservas extends StatefulWidget {
  const HojaReservas({
    super.key,
    required this.reservas,
    required this.repositorio,
    required this.pacienteId,
    this.reservasPasadas = const [],
    this.contextoTurnos = const [],
    this.contextoCatalogo,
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

  @override
  State<HojaReservas> createState() => _HojaReservasState();
}

class _HojaReservasState extends State<HojaReservas> {
  _SolapaReservas _solapa = _SolapaReservas.proximas;

  /// VM de «Pasadas» (RF-10 §5.3), montado con la semilla del portal y el
  /// repo/contexto compartidos. Sin filtros NUNCA toca el repo (cero HTTP
  /// al abrir la hoja); se destruye con la hoja.
  late final MisReservasMovilViewModel _modeloPasadas = MisReservasMovilViewModel(
    repositorio: widget.repositorio,
    pacienteId: widget.pacienteId,
    semillaPasadas: widget.reservasPasadas,
    contextoTurnos: widget.contextoTurnos,
    contextoCatalogo: widget.contextoCatalogo,
  );

  /// Borrar filtros desde el estado vacío filtrado (mismo camino que la
  /// barra: `vm.limpiarFiltros` — vuelve a semilla SIN consulta).
  static const _claveLimpiarVacio = Key('filtros-pasadas-limpiar-vacio');

  @override
  void dispose() {
    _modeloPasadas.dispose();
    super.dispose();
  }

  void _irAReservar(BuildContext context) {
    // El router se captura antes de cerrar: tras el pop el contexto de la
    // hoja deja de estar montado (por eso la variante `En` de la fachada,
    // que navega sobre el GoRouter directo). Secuencia observable: el pop
    // cierra el sheet ⇒ la fachada apila Reservar sobre Inicio (profundidad
    // 1 en ese momento ⇒ pushNamed) ⇒ el back desde Reservar vuelve a
    // Inicio con la hoja YA cerrada.
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    abrirPantallaMovilEn(router, RutaApp.pacienteReservarOrden);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppTheme.anchoTarjetaAuthMovil,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.espacioMd,
            0,
            AppTheme.espacioMd,
            AppTheme.espacioMd,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cabecera del modal (modal-header): título + cerrar.
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Mis reservas',
                      style: AppTheme.tituloSeccionMovil,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    tooltip: 'Cerrar',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: 1),
              const SizedBox(height: AppTheme.espacioMd),
              // Solapas Próximas / Pasadas (RF-10/11 del plan móvil 3).
              _solapasReservas(),
              const SizedBox(height: AppTheme.espacioMd),
              Flexible(
                fit: FlexFit.loose,
                child: _solapa == _SolapaReservas.proximas
                    ? _contenidoProximas()
                    : _contenidoPasadas(),
              ),
              const SizedBox(height: AppTheme.espacioMd),
              // Pie del modal (modal-footer): acceso a la reserva.
              FilledButton(
                onPressed: () => _irAReservar(context),
                child: const Text('Reservar orden'),
              ),
            ],
          ),
        ),
      ),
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
        if (proximas.isEmpty) return _estadoVacioProximas();
        return _listaDe(proximas, etiquetaEstadoDe: _etiquetaProximas);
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
          : 'Consulta agendada';

  /// Solapa «Pasadas» (RF-10 con filtros, plan Móvil 5 §6 M3):
  /// `ListenableBuilder` sobre [MisReservasMovilViewModel]. La barra de
  /// filtros (`FiltrosPasadas`) queda ENCIMA del contenido (es hijo de la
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
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Barra de filtros: dropdown de especialidad, rango de fechas,
            // orden (mini-pills) y limpiar — según el estado del VM.
            FiltrosPasadas(model: vm),
            const SizedBox(height: AppTheme.espacioMd),
            // Contrato error/lista (F5/F6): el banner se muestra ENCIMA del
            // contenido y NO lo reemplaza.
            if (vm.error case final mensaje?) ...[
              _BannerErrorPasadas(
                mensaje: mensaje,
                onReintentar: () async {
                  await vm.reintentar();
                },
              ),
              const SizedBox(height: AppTheme.espacioMd),
            ],
            // Progreso SOLO durante la consulta con filtros activos (§5.3);
            // la apertura y el limpiado son locales y nunca muestran carga.
            if (vm.cargando)
              const Padding(
                padding: EdgeInsets.only(bottom: AppTheme.espacioMd),
                child: LinearProgressIndicator(),
              ),
            // La lista vive en un Flexible INTERNO: le queda el alto que
            // sobra tras la barra/banner y el `shrinkWrap` la acota al
            // máximo disponible (cero overflow del RenderFlex — AGENTS
            // regla 5, también a 320px de alto chico).
            Flexible(
              fit: FlexFit.loose,
              child: vm.pasadas.isEmpty
                  ? _estadoVacioPasadas(vm.hayFiltrosActivos)
                  : _listaDe(
                      vm.pasadas,
                      // RF-10 pasadas = "realizada" (badge verde del token
                      // textoInsigniaConsulta, sin hardcodear) — FIJO para
                      // todas las filas.
                      etiquetaEstadoDe: (_) => 'Consulta realizada',
                    ),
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
  Widget _listaDe(
    List<VistaReserva> vistas, {
    required String Function(VistaReserva vista) etiquetaEstadoDe,
  }) => ListView(
        shrinkWrap: true,
        primary: false,
        children: [
          for (final (indice, vista) in vistas.indexed)
            Padding(
              padding: EdgeInsets.only(
                bottom: indice == vistas.length - 1 ? 0 : AppTheme.espacioLg - 4,
              ),
              child: TarjetaConsulta(
                key: ValueKey('hoja-${vista.codigo}'),
                fecha: vista.reserva.fecha,
                especialidad: vista.especialidad,
                etiquetaEstado: etiquetaEstadoDe(vista),
                lugar: vista.lugar,
                pie: _pieCancelarReserva(vista, _modeloPasadas),
              ),
            ),
        ],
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
      const SnackBar(content: Text('La reserva fue cancelada.')),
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
              color: activa ? AppTheme.superficie : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radioCampo),
            ),
            alignment: Alignment.center,
            child: Text(
              etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: activa
                  ? AppTheme.textoPestanaActiva
                  : AppTheme.textoPestanaInactiva,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioXs),
      decoration: BoxDecoration(
        color: AppTheme.fondoControl,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        border: Border.all(color: AppTheme.borde),
      ),
      child: Row(
        children: [
          solapa('Próximas', _SolapaReservas.proximas),
          solapa('Pasadas', _SolapaReservas.pasadas),
        ],
      ),
    );
  }

  /// Estado vacío de «Próximas» (texto del plan 0).
  Widget _estadoVacioProximas() => _cajaEstadoVacio(
    'Todavía no tenés consultas agendadas.',
  );

  /// Estados vacíos de «Pasadas» DIFERENCIADOS (§6 M3): sin filtros, el
  /// texto del historial; con filtros activos, «No hay reservas con esos
  /// filtros.» + botón «Limpiar filtros» (mismo camino `vm.limpiarFiltros`,
  /// vuelve a semilla SIN consulta).
  Widget _estadoVacioPasadas(bool conFiltros) {
    if (!conFiltros) {
      return _cajaEstadoVacio('No tenés consultas pasadas todavía.');
    }
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioLg),
      decoration: BoxDecoration(
        color: AppTheme.superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.borde),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'No hay reservas con esos filtros.',
            textAlign: TextAlign.center,
            style: AppTheme.textoEstadoVacioMovil,
          ),
          const SizedBox(height: AppTheme.espacioMd),
          Center(
            child: OutlinedButton.icon(
              key: _claveLimpiarVacio,
              icon: const Icon(Icons.filter_alt_off),
              label: const Text(FiltrosPasadas.textoLimpiar),
              onPressed: () async {
                await _modeloPasadas.limpiarFiltros();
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
      color: AppTheme.superficie,
      borderRadius: BorderRadius.circular(AppTheme.radio),
      border: Border.all(color: AppTheme.borde),
    ),
    alignment: Alignment.center,
    child: Text(
      texto,
      textAlign: TextAlign.center,
      style: AppTheme.textoEstadoVacioMovil,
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
            label: const Text('Reintentar'),
          ),
        ),
      ],
    );
  }
}
