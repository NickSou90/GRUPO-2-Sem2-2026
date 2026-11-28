import 'package:flutter/material.dart';

import '../../../../data/repositories/consultas_repo.dart';
import '../../../../data/repositories/crear_reserva_repo.dart';
import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../data/repositories/pase_repo.dart';
import '../../../../domain/models/pase_paciente.dart';
import '../../../../data/repositories/reserva_repo.dart';
import '../../../../domain/models/reserva.dart';
import '../../../componentes/panel/inicio_panel.dart';
import '../../../../routing/navegacion_movil.dart';
import '../../../../routing/ruta_app.dart';
import '../../../compartidas/novedades/novedades_view_model.dart';
import '../../../estilos/app_theme.dart';
import '../../../estilos/tema_inicio.dart';
import '../componentes/tarjeta_accion_movil.dart';
import '../componentes/tarjeta_consulta.dart';
import '../presentacion_reserva.dart';
import '../../pases/aviso_pases_por_vencer.dart';
import '../../pases/mis_pases_view_model.dart';
import 'inicio_paciente_movil_view_model.dart';

/// Tarjeta de consulta lista para el resumen del portal («Tu próxima
/// consulta»): el lugar/especialidad vienen de la presentación
/// (`VistaReserva`) — «Consultorio 3 · Orden MS-74921 · Número 7» igual
/// que el mock.
TarjetaConsulta tarjetaConsultaDe({required VistaReserva vista}) =>
    TarjetaConsulta(
      key: ValueKey(vista.codigo),
      fecha: vista.reserva.fecha,
      especialidad: vista.especialidad,
      etiquetaEstado: 'Consulta agendada',
      lugar: vista.lugar,
    );

/// Estado vacío de consultas del mock (`.inicio-vacio`): caja centrada.
Widget estadoVacioConsultas(BuildContext context) {
  final paleta = AppTheme.paleta(context);
  return Container(
    padding: const EdgeInsets.all(AppTheme.espacioLg),
    decoration: BoxDecoration(
      color: paleta.superficie,
      borderRadius: BorderRadius.circular(AppTheme.radio),
      border: Border.all(color: paleta.borde),
    ),
    alignment: Alignment.center,
    child: Text(
      'Todavía no tiene consultas agendadas.',
      textAlign: TextAlign.center,
      style: AppTheme.textoEstadoVacioMovil.copyWith(color: paleta.texto),
    ),
  );
}

/// Portal del paciente en móvil (F1), en este orden: «Su próxima
/// consulta», «¿Qué necesita hacer?» (atajo principal + 3 accesos
/// apilados) y «Su resumen» (los 4 indicadores de la web). Las novedades
/// no van acá: tienen su pestaña y su acceso. El encabezado (eyebrow +
/// saludo) vive en el shell (`ShellPacienteMovil`), como en el mockup.
///
/// Datos: repositorio por constructor — el shell SIEMPRE inyecta el repo
/// compartido (`crearReservaRepo`, fase de conexión §2.1); sin inyección
/// el fallback es la MISMA fábrica (`crearReservaRepo()`: HTTP por
/// defecto, `MEDISYNC_DEMO=true` el demo). [pacienteId] (RN-08) es el
/// usuario de la sesión real que el shell pasa por constructor; null →
/// identidad demo. Si el shell provee [modelo], la vista reutiliza ese
/// estado compartido; en tests/uso aislado administra uno propio.
class InicioPacienteMovilView extends StatefulWidget {
  const InicioPacienteMovilView({
    super.key,
    this.repositorio,
    this.novedades,
    this.pacienteId,
    this.ahora,
    this.repositorioConsultas,
    this.repositorioPases,
    this.modelo,
  });

  /// Pases del paciente: de ellos sale el indicador «Cant. Pases» (los
  /// vigentes). `null` (tests/demos) → el indicador queda en «—».
  final PasesPacienteRepo? repositorioPases;

  /// Fuente de reservas del paciente; null → fábrica `crearReservaRepo()`
  /// (fallback, igual que el shell).
  final ReservaRepo? repositorio;

  /// Historia clínica del shell: de ella sale el total de consultas
  /// realizadas del resumen. `null` (tests/demos) → el indicador queda en
  /// «—», igual que en la web.
  final ConsultasRepo? repositorioConsultas;

  /// Modelo compartido de novedades; null → solo semillas demo.
  final NovedadesViewModel? novedades;

  /// Modelo del shell; null → crea y administra uno propio.
  final InicioPacienteMovilViewModel? modelo;

  /// Paciente en sesión (RN-08); null → identidad demo (`pacienteDemoId`).
  final String? pacienteId;

  /// Reloj de la segmentación próximas/pasadas; null → `DateTime.now()`.
  /// Inyección para tests deterministas (mismo reloj fijo que el mock).
  final DateTime Function()? ahora;

  @override
  State<InicioPacienteMovilView> createState() =>
      _InicioPacienteMovilViewState();
}

/// Estado de la vista: `late final ReservaRepo _repositorio` y el VM del
/// portal. El VM REUSA la instancia de `ReservaRepo`: la del shell en modo
/// real o el fallback de la fábrica (`crearReservaRepo`, F7). Nunca hay una
/// segunda instancia (una sola fuente de verdad para el repo compartido).
///
/// La vista es `RouteAware` con el [observadorRutasApp] (decisión (a) del
/// gap §2.7): al recobrar visibilidad tras un pop sobre el portal, llama
/// `cargar()` del VM para refrescar el snapshot de reservas (el portal
/// queda VIVO bajo el destino apilado por la fachada móvil; el page-diff
/// del shell reutiliza la página base sin volver a correr `initState`).
class _InicioPacienteMovilViewState extends State<InicioPacienteMovilView>
    with RouteAware {
  /// ÚNICA instancia del repo (plan Móvil 5 §4.2): `widget.repositorio` del
  /// shell; la fábrica como fallback en tests/uso aislado. La usa el VM del
  /// portal (carga de «Tu próxima consulta»).
  late final ReservaRepo _repositorio =
      widget.repositorio ?? crearReservaRepo();

  late final InicioPacienteMovilViewModel _modelo;

  /// ¿Ya nos suscribimos al [observadorRutasApp]? `didChangeDependencies`
  /// corre una vez por dependencia cambiada (y al menos una al montar): sin
  /// guardia re-suscribimos en cada movida — el RouteObserver reemplaza la
  /// suscripción, pero el costo es evitable.
  bool _suscriptoRutas = false;

  @override
  void initState() {
    super.initState();
    _modelo = widget.modelo ??
        InicioPacienteMovilViewModel(
          repositorio: _repositorio,
          novedades: widget.novedades,
          pacienteId: widget.pacienteId ?? pacienteDemoId,
          ahora: widget.ahora,
        );
    _modelo.addListener(_refrescar);
    _modelo.cargar();
    _contarConsultas();
    _pases?.addListener(_refrescar);
    _pases?.cargar();
  }

  /// Pases del paciente (indicador «Cant. Pases»); null sin repo.
  late final MisPasesViewModel? _pases = widget.repositorioPases == null
      ? null
      : MisPasesViewModel(widget.repositorioPases!);

  /// Total de consultas realizadas (indicador del resumen); `null` → «—».
  int? _consultasRealizadas;

  Future<void> _contarConsultas() async {
    final repositorio = widget.repositorioConsultas;
    if (repositorio == null) return;
    try {
      final consultas = await repositorio.obtenerConsultasPaciente(
        widget.pacienteId ?? pacienteDemoId,
      );
      if (mounted) setState(() => _consultasRealizadas = consultas.length);
    } catch (_) {
      // Sin total: el indicador queda con «—».
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_suscriptoRutas) return;
    // Sin modal route (uso fuera de Navigator, teórico) no hay a quién
    // observar: la vista queda sin recarga, igual que antes de RouteAware.
    // En routers de tests SIN observers el `ModalRoute` existe igual y la
    // suscripción al observador global no dispara nada: inofensiva.
    // (`PageRoute<void>` es lo que el RouteObserver strip discretamente:
    // `ModalRoute.of` devuelve el supertipo — el push del shell móvil,
    // páginas Material, SIEMPRE calza.)
    final ModalRoute<Object?>? ruta = ModalRoute.of(context);
    if (ruta is PageRoute<void>) {
      observadorRutasApp.subscribe(this, ruta);
      _suscriptoRutas = true;
    }
  }

  @override
  void didPopNext() {
    // Recarga el portal al recobrar visibilidad (fachada móvil): el portal
    // queda vivo bajo el destino apilado y su snapshot de reservas agota —
    // ver plan móvil 2 §2.7 (decisión (a) del gap M2-M4). `cargar()` es
    // idempotente: relee el historial del repo COMPARTIDO y notifica; la
    // Reserva nueva del wizard entra por la MISMA instancia.
    _modelo.cargar();
    // Al volver (p. ej. de «Mis pases» o de una reserva) el total puede
    // haber cambiado.
    _pases?.cargar();
  }

  @override
  void dispose() {
    observadorRutasApp.unsubscribe(this);
    _modelo.removeListener(_refrescar);
    if (widget.modelo == null) _modelo.dispose();
    _pases?.removeListener(_refrescar);
    _pases?.dispose();
    super.dispose();
  }

  void _refrescar() => setState(() {});

  /// Recarga reservas y el total de consultas (deslizar para refrescar).
  Future<void> _refrescarTodo() => Future.wait([
    _modelo.cargar(),
    _contarConsultas(),
    if (_pases case final pases?) pases.cargar(),
  ]);

  /// Valor de un total de reservas: «—» mientras se cargan.
  String _total(Iterable<VistaReserva> reservas) =>
      _modelo.cargando ? InicioPanel.sinValor : '${reservas.length}';

  /// Los 4 indicadores del inicio web (`InicioPacienteView`), en una
  /// grilla de 2×2 para el ancho del teléfono.
  Widget _indicadores(BuildContext context) {
    final todas = [..._modelo.reservasProximas, ..._modelo.reservasPasadas];
    final paleta = AppTheme.paleta(context);
    final indicadores = [
      IndicadorPanel(
        key: const Key('indicador-cant-pases'),
        // Fachada móvil (cota de pila; el acceso es consumible).
        onTap: () => abrirPantallaMovil(context, RutaApp.pacientePases),
        icono: Icons.verified_outlined,
        etiqueta: 'Cant. Pases',
        valor: InicioPanel.formatear(cantidadPasesVigentes(_pases?.pases)),
        fondoIcono: paleta.acentoPublicoSuave,
        colorIcono: paleta.acentoPublicoOscuro,
      ),
      IndicadorPanel(
        key: const Key('indicador-reservas-proximas'),
        icono: Icons.event_available_outlined,
        etiqueta: 'Reservas próximas',
        valor: _total(_modelo.reservasProximas),
        fondoIcono: paleta.acentoPublicoSuave,
        colorIcono: paleta.acentoPublicoOscuro,
      ),
      IndicadorPanel(
        key: const Key('indicador-ordenes-emitidas'),
        icono: Icons.receipt_long_outlined,
        etiqueta: 'Órdenes emitidas',
        valor: _total(
          todas.where((v) => v.reserva.estado == EstadoReserva.EMITIDO),
        ),
        fondoIcono: paleta.fondoControl,
        colorIcono: paleta.primario,
      ),
      IndicadorPanel(
        key: const Key('indicador-consultas-realizadas'),
        icono: Icons.assignment_outlined,
        etiqueta: 'Consultas realizadas',
        valor: InicioPanel.formatear(_consultasRealizadas),
        fondoIcono: paleta.fondoControl,
        colorIcono: paleta.primario,
      ),
    ];
    Widget fila(Widget a, Widget b) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: a),
          const SizedBox(width: AppTheme.espacioAcceso),
          Expanded(child: b),
        ],
      ),
    );
    return Column(
      children: [
        fila(indicadores[0], indicadores[1]),
        const SizedBox(height: AppTheme.espacioAcceso),
        fila(indicadores[2], indicadores[3]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: RefreshIndicator(onRefresh: _refrescarTodo, child: _contenido()),
    );
  }

  Widget _contenido() {
    return SingleChildScrollView(
      primary: false,
      // Deslizar para refrescar aunque el contenido no llene la pantalla.
      physics: const AlwaysScrollableScrollPhysics(),
      // .msmov-content: padding 1rem y separación 1.25rem entre secciones.
      padding: const EdgeInsets.fromLTRB(
        AppTheme.espacioMd,
        AppTheme.espacioMd,
        AppTheme.espacioMd,
        AppTheme.espacioLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: const SelectorTemaInicio(),
          ),
          const SizedBox(height: AppTheme.espacioXs),
          // Orden: próxima consulta → ¿qué necesita hacer? → resumen. Las
          // novedades no van en el inicio: tienen su pestaña y su acceso.
          // Pases que vencen en los próximos días (sin ellos, nada).
          if (pasesPorVencer(
            _pases?.pases,
            hoy: DateTime.now(),
          ).isNotEmpty) ...[
            AvisoPasesPorVencer(
              pases: _pases?.pases,
              onVerPases: () =>
                  abrirPantallaMovil(context, RutaApp.pacientePases),
            ),
            const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          ],
          Text(
            'Su próxima consulta',
            style: AppTheme.tituloSeccionMovil.copyWith(
              color: AppTheme.paleta(context).texto,
            ),
          ),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          if (_modelo.proximaConsulta case final consulta?)
            tarjetaConsultaDe(vista: consulta)
          else
            estadoVacioConsultas(context),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          Text(
            '¿Qué necesita hacer?',
            style: AppTheme.tituloSeccionMovil.copyWith(
              color: AppTheme.paleta(context).texto,
            ),
          ),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          // Atajo principal (M5.2): Reservar orden.
          TarjetaAccionMovil.principal(
            titulo: 'Reservar orden',
            descripcion: 'Agende una consulta con uno de nuestros médicos',
            icono: Icons.calendar_month,
            // Fachada móvil: el atajo empuja el destino sobre el portal
            // (el back del wizard vuelve acá; tabs se recorren con la
            // barra inferior).
            onTap: () =>
                abrirPantallaMovil(context, RutaApp.pacienteReservarOrden),
          ),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          _accesos(),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          Text(
            'Su resumen',
            style: AppTheme.tituloSeccionMovil.copyWith(
              color: AppTheme.paleta(context).texto,
            ),
          ),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          _indicadores(context),
        ],
      ),
    );
  }

  /// Accesos del portal: Mis reservas · Historia clínica · Novedades, uno
  /// arriba del otro a ancho completo (con 3 accesos la grilla de 2
  /// columnas dejaba uno solo). «Cerrar sesión» y «Mi perfil» viven en el
  /// menú del avatar de la cabecera, como en la web.
  Widget _accesos() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TarjetaAccionMovil(
        titulo: 'Mis reservas',
        descripcion: 'Revise sus reservas próximas y pasadas, o cancele una.',
        icono: Icons.watch_later,
        // Plan móvil 10 (ETA 4, decisión 5 de §5): navega por la fachada
        // con SEMÁNTICA DE TAB (`irATabMovil`, NO `abrirPantallaMovil`, que
        // a cota 2 haría pushReplacement y mataría la pestaña de origen):
        // la pila queda `[Inicio, Reservas]` y el back vuelve a Inicio.
        onTap: () => irATabMovil(context, RutaApp.pacienteReservas),
      ),
      const SizedBox(height: AppTheme.espacioAcceso),
      TarjetaAccionMovil(
        titulo: 'Historia clínica',
        descripcion: 'Consulte la información de sus consultas realizadas.',
        icono: Icons.assignment,
        // Fachada móvil (cota de pila; el acceso es consumible).
        onTap: () =>
            abrirPantallaMovil(context, RutaApp.pacienteHistoriaClinica),
      ),
      const SizedBox(height: AppTheme.espacioAcceso),
      TarjetaAccionMovil(
        titulo: 'Mis pases',
        descripcion: 'Vea sus pases a especialidades y cuándo vencen.',
        icono: Icons.verified_outlined,
        // Fachada móvil (cota de pila; el acceso es consumible).
        onTap: () => abrirPantallaMovil(context, RutaApp.pacientePases),
      ),
      const SizedBox(height: AppTheme.espacioAcceso),
      TarjetaAccionMovil(
        titulo: 'Novedades',
        descripcion: 'Avisos y novedades de la institución.',
        icono: Icons.campaign,
        // Fachada móvil (cota de pila; el acceso es consumible).
        onTap: () => abrirPantallaMovil(context, RutaApp.pacienteNovedades),
      ),
    ],
  );
}
