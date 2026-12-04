import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../data/repositories/crear_reserva_repo.dart';
import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../data/repositories/reserva_repo.dart';
import '../../../../routing/navegacion_movil.dart';
import '../../../componentes/banner_mensaje.dart';
import '../../../estilos/app_theme.dart';
import '../inicio/mis_reservas_movil_view_model.dart';
import 'panel_reservas.dart';
import '../../../../l10n/idioma_app.dart';

/// Pestaña «Reservas» del paciente en móvil (RF-10/11 + RF-09, plan móvil
/// 10 — ETA 2): el LISTADO de reservas a página completa en columna (como
/// Historia Clínica — es una pestaña del shell, no un modal: SIN contenedor
/// de ancho 414px). El cuerpo es [PanelReservas] (solapas Próximas/Pasadas,
/// filtros RF-10, cancelación RF-09, banner y estados vacíos — el mismo
/// cuerpo de la hoja del portal), montado con el VM AUTÓNOMO
/// (`MisReservasMovilViewModel.autonomo`, decisión 4 de §5): la pestaña se
/// autoabastece — UNA consulta `obtenerReservasPaciente` al repo +
/// segmentación F4 (próximas asc / pasadas desc, semilla de «Pasadas»),
/// más el contexto de nombres (catálogo + turnos del MISMO repo, como el
/// portal F7 — sin datos hardcodeados, regla 1 de AGENTS.md).
///
/// El título/subtítulo de la cabecera («Mis reservas») vive en el SHELL
/// (`seleccionarShellPaciente` de `rutas_roles.dart`, mismo patrón que
/// Historia Clínica): esta vista NO repite encabezado.
///
/// Datos: la vista NUNCA instancia fuentes de más — [repositorio] recibe la
/// ÚNICA instancia del shell (`reservas` en `rutas_roles.dart`); null → la
/// fábrica única `crearReservaRepo()` (HTTP por defecto,
/// `MEDISYNC_DEMO=true` el mock), igual que portal/historia clínica.
/// [pacienteId] (RN-08) es el `usuarioId` de la sesión real; null →
/// identidad demo. En HTTP el backend ignora el id (resuelve por token).
///
/// Estado inicial del VM: `cargandoInicial` (spinner) → `listo` (panel) /
/// `errorInicial` (banner + «Reintentar», patrón F5 — la recarga re-ejecuta
/// `montar()`). `RouteAware` con [observadorRutasApp]: al recobrar
/// visibilidad (`didPopNext`, p. ej. el back desde el wizard con una
/// reserva confirmada) recarga el montaje — la reserva nueva aparece en
/// «Próximas» (mismo patrón del portal, plan móvil 2 §2.7).
class ReservasMovilView extends StatefulWidget {
  const ReservasMovilView({
    super.key,
    this.repositorio,
    this.pacienteId,
    this.ahora,
  });

  /// Fuente de reservas del paciente; null → fábrica `crearReservaRepo()`
  /// (fallback, igual que el shell). El VM autónomo y el panel COMPARTEN
  /// esta instancia: los filtros RF-10 y la cancelación RF-09 del panel
  /// consultan el MISMO repo que el montaje leyó.
  final ReservaRepo? repositorio;

  /// Paciente en sesión (RN-08); null → identidad demo (`pacienteDemoId`).
  final String? pacienteId;

  /// Reloj de la segmentación F4 del montaje; null → `DateTime.now()`.
  /// Inyección para tests deterministas (mismo reloj que el mock).
  final DateTime Function()? ahora;

  @override
  State<ReservasMovilView> createState() => _ReservasMovilViewState();
}

/// Estado de la vista: VM autónomo + `RouteAware` (mismo patrón del portal
/// `inicio_paciente_movil_view.dart`). El VM vive y muere acá; el panel lo
/// recibe inyectado ([PanelReservas.modelo]) y NO lo despacha.
class _ReservasMovilViewState extends State<ReservasMovilView>
    with RouteAware {
  /// ÚNICA instancia del repo (plan Móvil 5 §4.2): `widget.repositorio` del
  /// shell; la fábrica como fallback en tests/uso aislado. La usan el VM
  /// autónomo (montaje) y el panel (filtros/cancelación).
  late final ReservaRepo _repositorio =
      widget.repositorio ?? crearReservaRepo();

  late final MisReservasMovilViewModel _modelo = MisReservasMovilViewModel
      .autonomo(
    repositorio: _repositorio,
    pacienteId: widget.pacienteId ?? pacienteDemoId,
    ahora: widget.ahora,
  );

  /// ¿Ya nos suscribimos al [observadorRutasApp]? Igual que el portal:
  /// `didChangeDependencies` corre una vez por dependencia cambiada (y al
  /// menos una al montar) — sin guardia re-suscribimos en cada movida.
  bool _suscriptoRutas = false;

  @override
  void initState() {
    super.initState();
    _modelo.addListener(_refrescar);
    // Montaje autónomo (1 consulta + segmentación F4): el arranque NO
    // depende de semillas del portal.
    unawaited(_modelo.montar());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_suscriptoRutas) return;
    // Sin modal route (uso fuera de Navigator, teórico) no hay a quién
    // observar: la vista queda sin recarga (mismo fallo-seguro del portal).
    final ModalRoute<Object?>? ruta = ModalRoute.of(context);
    if (ruta is PageRoute<void>) {
      observadorRutasApp.subscribe(this, ruta);
      _suscriptoRutas = true;
    }
  }

  @override
  void didPopNext() {
    // Recarga al recobrar visibilidad (fachada móvil): la pestaña queda
    // VIVA debajo de lo apilado (p. ej. el wizard abierto con la FAB de la
    // ETA 3) y su snapshot agota — `montar()` re-lee el repo COMPARTIDO y
    // la reserva confirmada entra en «Próximas». El contexto de nombres ya
    // cargado NO se repite («sin segunda carga del catálogo si el VM ya lo
    // trae»).
    unawaited(_modelo.montar());
  }

  @override
  void dispose() {
    observadorRutasApp.unsubscribe(this);
    _modelo.removeListener(_refrescar);
    _modelo.dispose();
    super.dispose();
  }

  void _refrescar() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: _cuerpo(),
    );
  }

  /// Cuerpo por estado del montaje autónomo:
  /// - `cargandoInicial` → spinner centrado (la primera consulta en vuelo).
  /// - `errorInicial` → banner F5 + «Reintentar» (re-ejecuta `montar`).
  /// - listo → [PanelReservas] a página completa (el VM autónomo va
  ///   INYECTADO: filtros RF-10 y cancelación RF-09 sobre el MISMO VM).
  Widget _cuerpo() {
    if (_modelo.cargandoInicial) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = _modelo.errorInicial;
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BannerMensaje(tipo: TipoBanner.error, texto: error),
            const SizedBox(height: AppTheme.espacioMd),
            Center(
              child: TextButton.icon(
                onPressed: () => unawaited(_modelo.reintentar()),
                icon: const Icon(Icons.refresh),
                label: Text(textosActuales.comunReintentar),
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.espacioMd,
        AppTheme.espacioMd,
        AppTheme.espacioMd,
        AppTheme.espacioLg,
      ),
      child: PanelReservas(
        // VM AUTÓNOMO inyectado (decisión 4 de §5): el panel NO crea el
        // suyo ni es dueño del ciclo de vida — la recarga del `didPopNext`
        // reflota AMBAS solapas sobre el mismo estado.
        modelo: _modelo,
        // Las listas del VM (semillas del panel inyectado no se usan, pero
        // el contrato del panel las pide: son las mismas, F4).
        reservas: _modelo.proximas,
        repositorio: _repositorio,
        pacienteId: _modelo.pacienteId,
      ),
    );
  }
}
