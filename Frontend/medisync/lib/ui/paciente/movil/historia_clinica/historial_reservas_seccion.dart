// Sección «Historial de reservas» de la tab «Historia» (RF-10, plan
// Móvil 6 §2.2): la MISMA pila congelada del plan Móvil 5 (barra
// `FiltrosPasadas` + `MisReservasMovilViewModel` + `TarjetaConsulta`)
// presentada como columna HIJA del scroll de la pantalla (sin modal
// nuevo, sin otra scroll — vive adentro del `.msmov-content`).
//
// DOS correcciones de dominio del plan (§2.2, defecto heredado §8.4):
//   ① el badge de cada fila es el ESTADO REAL (`vista.etiquetaEstado` —
//     Confirmada/Cancelada/Emitida, resuelto fila a fila) y NO el literal
//     constante «Consulta realizada» que la hoja del inicio aún pasa;
//   ② wording de dominio RESERVA: vacíos «No tenés reservas registradas
//     todavía.» / «No hay reservas con esos filtros.» + «Limpiar
//     filtros». La sección NO se titula «Consultas» ni comparte textos
//     con la de arriba (F8: dominios distintos).
//
// El loader (`HistorialSeccionMovilViewModel`, M2) hidrata al montar y
// arma la semilla F4; el `MisReservasMovilViewModel` se monta con esa
// semilla al `listo` (idéntico armado que la hoja) y MUERE con la
// sección — la hoja vive gratis; la sección SÍ hidrata (se declara, no
// es regresión §3).
//
// Tokens SOLO `AppTheme` (regla 2 AGENTS.md); keys de test prefijadas
// `historial-seccion-` (estilo de `FiltrosPasadas`).
import 'package:flutter/material.dart';

import '../../../../data/repositories/reserva_repo.dart';
import '../../../../domain/logica_cancelacion.dart';
import '../../../componentes/banner_mensaje.dart';
import '../../../estilos/app_theme.dart';
import '../../componentes/boton_cancelar_reserva.dart';
import '../../componentes/dialogo_cancelar_reserva.dart';
import '../componentes/tarjeta_consulta.dart';
import '../inicio/filtros_pasadas.dart';
import '../inicio/mis_reservas_movil_view_model.dart';
import '../presentacion_reserva.dart';
import 'historial_seccion_movil_view_model.dart';

/// Sección RF-10 de la tab «Historia» (plan Móvil 6 §2.2): encabezado
/// («Historial de reservas» + badge «N reservas») y, debajo, el bloque
/// «Pasadas» completo del deslizable con las correcciones de dominio.
class HistorialReservasSeccion extends StatefulWidget {
  const HistorialReservasSeccion({
    super.key,
    required this.repositorioReservas,
    required this.pacienteId,
  });

  /// Repo compartido del shell (la ÚNICA instancia `reservas` de
  /// rutas_roles — F6): el loader lo lee una vez y el VM de la sección
  /// consulta en él SOLO con filtros activos (la hoja igual).
  final ReservaRepo repositorioReservas;

  /// Paciente de la lectura (RN-08): `usuarioId` de la sesión real o el
  /// demo (`pacienteDemoId`) — lo resuelve la pantalla (§4.2). En HTTP el
  /// backend lo ignora (resuelve por token); solo alimenta al mock.
  final String pacienteId;

  // — Claves de verificación (widget tests y M4) —
  /// Contenedor raíz de la sección (encabezado + barra + lista).
  static const claveSeccion = Key('historial-seccion-raiz');

  /// Placeholder de carga de la hidratación inicial (loader `cargando`).
  static const claveCargando = Key('historial-seccion-cargando');

  /// Banner del estado error(banner) del LOADER (F5).
  static const claveBanner = Key('historial-seccion-banner-error');

  /// Botón «Reintentar» del banner del loader.
  static const claveReintentar = Key('historial-seccion-reintentar');

  /// Contenido listo (encabezado + barra de filtros + bloque de lista).
  static const claveContenido = Key('historial-seccion-contenido');

  /// Estado vacío SIN filtros («No tenés reservas registradas todavía.»).
  static const claveVacio = Key('historial-seccion-vacio');

  /// Botón «Limpiar filtros» del estado vacío filtrado (mismo camino que
  /// la barra: `vm.limpiarFiltros` — vuelve a semilla SIN consulta).
  static const claveLimpiarVacio = Key('historial-seccion-limpiar-vacio');

  /// Lista de resultadas (`TarjetaConsulta` por fila con badge REAL).
  static const claveLista = Key('historial-seccion-lista');

  // — Textos de dominio RESERVA (corrección ② del plan) —
  /// Vacío del historial sin filtros (§2.2): wording de reservas, NO
  /// «consultas» (F8).
  static const textoVacioSinFiltros =
      'No tenés reservas registradas todavía.';

  /// Vacío con filtros activos (§2.2), idéntico a la hoja del inicio.
  static const textoVacioConFiltros = 'No hay reservas con esos filtros.';

  /// Hint del encabezado (la barra filtrable es la reutilizada del plan 5).
  static const textoHint = 'Recientes primero, filtrable por especialidad '
      'y fechas';

  @override
  State<HistorialReservasSeccion> createState() =>
      _HistorialReservasSeccionState();
}

class _HistorialReservasSeccionState extends State<HistorialReservasSeccion> {
  /// Loader M2 (F5): hidrata historial + catálogo + turnos del MISMO repo;
  /// vive y muere con la sección.
  late final HistorialSeccionMovilViewModel _loader =
      HistorialSeccionMovilViewModel(
    repositorio: widget.repositorioReservas,
    pacienteId: widget.pacienteId,
  );

  /// VM «Pasadas» (misma clase que la hoja del plan 5): se monta UNA vez
  /// al primer `listo` del loader con la semilla y el contexto hidratados
  /// — relación de vida idéntica a la de la hoja: muere con la sección.
  MisReservasMovilViewModel? _modeloPasadas;

  @override
  void initState() {
    super.initState();
    _loader.addListener(_alCambiarLoader);
    // Re-hidrata en cada visita a la tab (TODO plan móvil 6 §8.1): caché de
    // contexto (catálogo/turnos) por sesión en el shell si el tráfico real
    // lo justifica.
    _loader.cargar();
  }

  @override
  void dispose() {
    _loader.removeListener(_alCambiarLoader);
    _loader.dispose();
    // La vida del VM de pasadas es la de la hoja: muere con la sección.
    _modeloPasadas?.dispose();
    super.dispose();
  }

  /// Cada aviso del loader: si llegó con semilla y todavía no acoplo a
  /// ningún VM, monto `MisReservasMovilViewModel` con esa semilla
  /// (idéntico armado que la hoja, §2.3). Los rehidrataciones posteriores
  /// (exitosos o no) NO re-montan el VM: la lista vigente conserva su
  /// estado de filtros (divergencia documentada — ver reporte del M3).
  void _alCambiarLoader() {
    final semilla = _loader.semillaPasadas;
    if (semilla != null && _modeloPasadas == null) {
      _modeloPasadas = MisReservasMovilViewModel(
        repositorio: widget.repositorioReservas,
        pacienteId: widget.pacienteId,
        semillaPasadas: semilla,
        contextoTurnos: _loader.turnos,
        contextoCatalogo: _loader.catalogo,
      );
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Loader cargando SIN semilla: placeholder modesto de la casa (F2 —
    // la pantalla del plan móvil 3 usa otro igual para las consultas).
    if (_modeloPasadas == null && _loader.error == null) {
      if (_loader.cargando) {
        return const SizedBox(
          key: HistorialReservasSeccion.claveCargando,
          height: 96,
          child: Center(child: CircularProgressIndicator()),
        );
      }
    }

    return Column(
      key: HistorialReservasSeccion.claveSeccion,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Contrato F5 de la pantalla completa: el banner del ERROR del
        // loader se muestra ENCIMA y NO reemplaza — si hay semilla de un
        // listo previo, la sección sigue debajo (como la lista de F2).
        // Doble-protección UX (revisión plan móvil 6): el Reintentar del
        // loader queda DESHABILITADO mientras la hidratación está en
        // vuelo (el guard del VM M2 ya hace ignore-safe; el disabled
        // evita el tap fantasma en el frame intermedio).
        if (_loader.error case final mensaje?) ...[
          _BannerErrorLoader(
            mensaje: mensaje,
            onReintentar: _loader.cargando
                ? null
                : () async => _loader.reintentar(),
          ),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
        ],
        if (_modeloPasadas case final vm?) _contenido(vm),
      ],
    );
  }

  /// Bloque listo: encabezado + barra (plan 5 tal cual) + contrato
  /// error/lista F5 propio del `MisReservasMovilViewModel` + lista con
  /// badge del ESTADO REAL por fila.
  Widget _contenido(MisReservasMovilViewModel vm) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final cantidad = vm.pasadas.length;
        return Column(
          key: HistorialReservasSeccion.claveContenido,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _encabezado(cantidad),
            const SizedBox(height: AppTheme.espacioMd),
            // Barra reutilizada TAL CUAL (§2.2: NO replica lógica): el
            // mismo `FiltrosPasadas` de la hoja (dropdown, rango, orden,
            // limpiar).
            FiltrosPasadas(model: vm),
            const SizedBox(height: AppTheme.espacioMd),
            // Banner F5 propio del VM de pasadas (reintento → vm).
            if (vm.error case final mensaje?) ...[
              _BannerErrorPasadas(
                mensaje: mensaje,
                onReintentar: () async => vm.reintentar(),
              ),
              const SizedBox(height: AppTheme.espacioMd),
            ],
            // Línea de progreso SOLO mientras vuela la consulta filtrada
            // (la apertura y el limpiado son locales — igual que la hoja).
            if (vm.cargando)
              const Padding(
                padding: EdgeInsets.only(bottom: AppTheme.espacioMd),
                child: LinearProgressIndicator(),
              ),
            vm.pasadas.isEmpty
                ? (vm.hayFiltrosActivos
                    ? _vacioConFiltros(vm)
                    : _vacioSinFiltros())
                : _listaDe(vm.pasadas, vm),
          ],
        );
      },
    );
  }

  /// Encabezado estilo `_encabezadoConsultas` de la pantalla (F2) pero de
  /// dominio RESERVA (NO «consultas», F8): título + hint + badge contador.
  Widget _encabezado(int cantidad) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Historial de reservas',
                style: AppTheme.tituloSeccionConsultasMovil,
              ),
              const SizedBox(height: 4),
              Text(
                HistorialReservasSeccion.textoHint,
                style: AppTheme.textoHintMovil,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppTheme.espacioSm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.espacioMd,
            vertical: AppTheme.espacioXs + 2,
          ),
          decoration: BoxDecoration(
            color: AppTheme.primarioSuave,
            borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
          ),
          child: Text(
            '$cantidad ${cantidad == 1 ? 'reserva' : 'reservas'}',
            maxLines: 1,
            style: AppTheme.textoInsigniaContador,
          ),
        ),
      ],
    );
  }

  /// Lista de resultadas — EXACTO al `_listaDe` de la hoja, con la
  /// corrección ① del plan: el badge de CADA fila es el ESTADO real de la
  /// reserva (`vista.etiquetaEstado` de `VistaReserva`), resuelto fila a
  /// fila por la presentación (Confirmada/Cancelada/Emitida).
  ///
  /// RF-09 (plan móvil 9 §6 M3, segunda superficie): cada fila lleva el
  /// pie de cancelación REUSADO (`evaluarCancelacion` +
  /// `BotonCancelarReserva` + `DialogoCancelarReserva` — nada duplicado).
  /// POR LA SEGMENTACIÓN F4 congelada del plan 6, esta lista JAMÁS incluye
  /// una reserva cancelable (las futuras `RESERVADO` quedan fuera): el pie
  /// sale siempre GRIS aquí y su tap explica el motivo — el wiring del
  /// diálogo confirmativo queda igualmente instrumentado (§7.3 aplica los
  /// mismos 5 puntos cuando una superficie conserve ese estado de lista).
  Widget _listaDe(List<VistaReserva> vistas, MisReservasMovilViewModel vm) =>
      ListView(
        key: HistorialReservasSeccion.claveLista,
        shrinkWrap: true,
        primary: false,
        children: [
          for (final (indice, vista) in vistas.indexed)
            Padding(
              padding: EdgeInsets.only(
                bottom: indice == vistas.length - 1 ? 0 : AppTheme.espacioLg - 4,
              ),
              child: TarjetaConsulta(
                key: ValueKey('historial-seccion-${vista.codigo}'),
                fecha: vista.reserva.fecha,
                especialidad: vista.especialidad,
                etiquetaEstado: vista.etiquetaEstado,
                lugar: vista.lugar,
                pie: _pieCancelarReserva(vista, vm),
              ),
            ),
        ],
      );

  /// Pie de cancelación de UNA fila (RF-09, §6 M3) — MISMA forma que la
  /// del panel de reservas (`panel_reservas.dart`): precheck de
  /// presentación + spinner SOLO en la fila en vuelo o el
  /// `BotonCancelarReserva` con su key congelada. Es el patrón
  /// privado-a-cada-vista de la casa (igual
  /// que `_BannerErrorPasadas`), sobre piezas del §5 compartidas.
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

  /// Confirmación RF-09 (§6 M3, segunda superficie): `DialogoCancelarReserva`
  /// con el detalle de la fila; su callback PROPAGA `ApiError` (banner
  /// interno del diálogo, RNF-09) y el VM del RF-10 recarga su listado en
  /// el éxito. Tras el pop exitoso → `SnackBar` de la casa y la recarga de
  /// la sección (§7.3): `_loader.cargar()` re-hidrata con la máquina F5 de
  /// la casa (la lista vigente conserva su estado de filtros y su VM
  /// montado — guard de reentrada ya instrumentado). El flag solo se sube
  /// si el VM terminó sin lanzar: «Volver» y los errores no generan
  /// feedback.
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
    // Recarga de la SECCIÓN (§7.3): la misma hidratación del loader
    // (historial+catálogo+turnos). Un `ApiError` acá es la máquina F5
    // del loader (banner + Reintentar encima del contenido vigente).
    await _loader.cargar();
  }

  /// Detalle es-UY de la fila para el diálogo: lo compone la presentación
  /// (`VistaReserva`, cero datos hardcodeados — regla 1 AGENTS.md).
  String _detalleFila(VistaReserva vista) =>
      '${TarjetaConsulta.formatearFechaLarga(vista.reserva.fecha)} · '
      '${vista.especialidad} · ${vista.lugar}';

  /// Vacío SIN filtros (corrección ②): caja del mockup con el texto de
  /// dominio reserva.
  Widget _vacioSinFiltros() => Container(
        key: HistorialReservasSeccion.claveVacio,
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        decoration: BoxDecoration(
          color: AppTheme.superficie,
          borderRadius: BorderRadius.circular(AppTheme.radio),
          border: Border.all(color: AppTheme.borde),
        ),
        alignment: Alignment.center,
        child: Text(
          HistorialReservasSeccion.textoVacioSinFiltros,
          textAlign: TextAlign.center,
          style: AppTheme.textoEstadoVacioMovil,
        ),
      );

  /// Vacío CON filtros activos (corrección ② + limpiar desde el vacío,
  /// igual que la hoja: `vm.limpiarFiltros`, SIN consulta).
  Widget _vacioConFiltros(MisReservasMovilViewModel vm) {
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
            HistorialReservasSeccion.textoVacioConFiltros,
            textAlign: TextAlign.center,
            style: AppTheme.textoEstadoVacioMovil,
          ),
          const SizedBox(height: AppTheme.espacioMd),
          Center(
            child: OutlinedButton.icon(
              key: HistorialReservasSeccion.claveLimpiarVacio,
              icon: const Icon(Icons.filter_alt_off),
              label: const Text(FiltrosPasadas.textoLimpiar),
              onPressed: () async {
                await vm.limpiarFiltros();
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Banner del estado error(banner) del LOADER (F5/F6 — la pantalla de la
/// Historia usa otro igual para sus consultas): `BannerMensaje` con el
/// `mensajeDeBackend` tal cual (RNF-09) y acción Reintentar →
/// `loader.reintentar` (misma hidratación que falló). El callback puede
/// ser null: con el loader EN VUELO (`cargando`) el botón queda
/// DESHABILITADO (doble-protección del guard de reentrada del VM).
class _BannerErrorLoader extends StatelessWidget {
  const _BannerErrorLoader({required this.mensaje, required this.onReintentar});

  final String mensaje;
  final VoidCallback? onReintentar;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: HistorialReservasSeccion.claveBanner,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BannerMensaje(tipo: TipoBanner.error, texto: mensaje),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            key: HistorialReservasSeccion.claveReintentar,
            onPressed: onReintentar,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ),
      ],
    );
  }
}

/// Banner F5 del `MisReservasMovilViewModel` de la sección (mismo shape
/// que `_BannerErrorPasadas` de la hoja — es privado allá).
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
