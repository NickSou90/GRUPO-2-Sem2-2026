import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/datos_demo_paciente.dart';
import 'package:medisync/data/repositories/datos_demo_reserva.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/routing/navegacion_movil.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/confirmacion_reserva/confirmacion_reserva_movil_view.dart';
import 'package:medisync/ui/paciente/movil/inicio/inicio_paciente_movil_view.dart';
import 'package:medisync/ui/paciente/movil/presentacion_reserva.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/componentes/fechas_es.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/reservar_orden_movil_view.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/textos_reserva_orden.dart';
import 'package:medisync/ui/paciente/movil/reservas/reservas_movil_view.dart';
import 'package:medisync/ui/paciente/reservar_orden/componentes/calendario_disponibilidad.dart';
import 'package:medisync/ui/paciente/reservar_orden/reservar_orden_view_model.dart';

/// Reloj fijo compartido por TODO el test (repo, semillas demo, portal,
/// pestaña y segmentación de próximas): si delegamos en `DateTime.now()`
/// real, el reloj fijo de la vista (2026-11-01 08:00) y el de los seeds
/// relativos se DESINCRONIZARÍAN y la tarjeta elegida por el portal dejaría
/// de coincidir con `proximas.first`. (Mismo reloj que
/// `inicio_paciente_movil_view_test`.)
DateTime relojFijo() => DateTime(2026, 11, 1, 8);

/// PÁGINAS VISIBLES del Navigator del shell (espejo del helper de la
/// fachada, misma unidad que `_profundidadDePila`): lectura directa de la
/// geometría del harness para congelar las pilas del recorrido.
int paginasVisiblesDelShell(GoRouter router) => router
    .routerDelegate.currentConfiguration.matches
    .whereType<ShellRouteMatch>()
    .single
    .matches
    .length;

/// Titular del panel del día elegido (`PanelHorariosDiaMovil`):
/// «Miércoles 18 de noviembre · 12 horarios».
String _etiquetaDia(DiaDisponible dia) =>
    '${nombreDiaSemana(dia.fecha)} ${fechaLargaSinAnio(dia.fecha)} · '
    '${dia.total}'
    '${dia.total == 1 ? TextosReservaOrden.sufijoDiaSingular : TextosReservaOrden.sufijoDiaPlural}';

/// Toca el día [fecha] del calendario de disponibilidad, avanzando de mes
/// si hace falta.
Future<void> tocarDiaCalendario(WidgetTester tester, DateTime fecha) async {
  final celda = find.byKey(CalendarioDisponibilidad.claveDia(fecha));
  for (var i = 0; i < 12 && celda.evaluate().isEmpty; i++) {
    final siguiente = find.byKey(CalendarioDisponibilidad.claveMesSiguiente);
    await tester.ensureVisible(siguiente);
    await tester.tap(siguiente);
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(celda);
  await tester.pumpAndSettle();
  await tester.tap(celda);
  await tester.pumpAndSettle();
}

bool _mismaFecha(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Flujo E2E del wiring M4 con el mock real (plan móvil 2 §2.7, M1.4 del
/// plan Móvil 4) — RECORRIDO NUEVO del plan móvil 10 (ETA 4): ya no existe
/// la hoja «Mis reservas» del portal; el camino de creación es el FAB de la
/// PESTAÑA Reservas y el listado vive en la pestaña con el VM AUTÓNOMO.
/// El portal, la pestaña y el wizard COMPARTEN la MISMA instancia del
/// `ReservaRepoMock`, así que lo reservado aparece en la pestaña (la
/// ocupación viva de la agenda es la lectura directa del mismo estado). La
/// confirmación navega con el paquete `DatosConfirmacionReserva` (extra),
/// igual que la web.
///
/// GEOMETRÍA (M2-M4 del plan «botón atrás» + ETAs 3/4 del plan móvil 10):
/// las rutas van dentro de un `ShellRoute` mínimo EQUIVALENTE EN
/// ESTRUCTURA al de `crearRutasPaciente` (mismo patrón del harness de
/// `test/routing/navegacion_movil_test.dart`). El builder del shell replica
/// el wiring REAL de `seleccionarShellPaciente` para el FAB: SOLO en la
/// pestaña Reservas, y apila el wizard con `abrirPantallaMovil(...,
/// apilar: true)` — desde una tab la pila visible ya es
/// `[Inicio, Reservas]` = cota 2; un abrir normal haría pushReplacement
/// MATANDO la pestaña (riesgo nº1 del plan). El portal y la pestaña son
/// `RouteAware` y recargan su VM al recobrar visibilidad (`didPopNext`,
/// observador montado con `observers:[observadorRutasApp]` AMBOS routers —
/// el de acá y el real de `crearAppRouter`); el test lo verifica
/// END-TO-END.
///
/// Determinismo: los seeds demo (`DatosDemoReserva`) resuelven sus fechas
/// relativas al reloj, y el portal y la pestaña segmentan con ese mismo
/// reloj fijo (`relojFijo`, 2026-11-01 08:00), inyectado en repo, semillas
/// y vistas — nunca `DateTime.now()` real. El test DERIVA del seed/estado
/// del repo la fecha libre, la reserva nueva y los textos esperados —
/// nunca literales de fecha/número que envejezcan.
void main() {
  testWidgets(
      'FAB Reservas → wizard → confirmación → «Nueva Reserva» pila '
      '[Inicio, Wizard] → la nueva reserva aterriza en la pestaña',
      (tester) async {
    // Repo + semillas con el MISMO reloj fijo que las vistas: la
    // segmentación próximas/pasadas del portal y de la pestaña es
    // determinista (con el reloj fijo las semillas demo quedan el
    // miércoles 4/11 y el miércoles 11/11, ambas «a futuro»).
    final repo = ReservaRepoMock(ahora: relojFijo);
    final semilla = DatosDemoReserva.demo(ahora: relojFijo);
    final catalogo = await repo.cargarCatalogo();
    final turnos = await repo.listarTurnosHabilitados();
    final turnoTerapia = turnos.firstWhere(
      (turno) => turno.nombreMedico == 'Dr. Orlando Fernández',
    );
    final novedades = NovedadesViewModel();
    addTearDown(novedades.dispose);
    final router = GoRouter(
      initialLocation: RutaApp.paciente.path,
      // Decisión (a) del gap §2.7: portal y pestaña recargan con
      // `RouteAware` al recobrar visibilidad — el router de prueba monta
      // el MISMO observador global que el app real (`crearAppRouter`).
      observers: [observadorRutasApp],
      routes: [
        // ShellRoute mínimo: el portal, la pestaña y sus destinos viven en
        // el Navigator del shell, igual que `crearRutasPaciente` (los
        // page-builders de cada ruta ya traen su propio Scaffold +
        // SafeArea del harness original — solo se los mete dentro del
        // shell). El builder replica el wiring del FAB real de
        // `seleccionarShellPaciente` (ETA 3 del plan móvil 10).
        ShellRoute(
          builder: (context, state, nav) => Scaffold(
            // FAB «Crear nueva reserva»: SOLO en la pestaña Reservas (en
            // wizard/confirmación/portal NO hay FAB — el destino REAL lo
            // da `topRoute`, exactamente como `_destinoPaciente` real).
            floatingActionButton:
                state.topRoute?.name == RutaApp.pacienteReservas.name
                    ? FloatingActionButton.extended(
                        key: const Key('reservas-fab-crear'),
                        tooltip: 'Crear nueva reserva',
                        icon: const Icon(Icons.add),
                        label: const Text('Crear nueva reserva'),
                        onPressed: () => abrirPantallaMovil(
                          context,
                          RutaApp.pacienteReservarOrden,
                          apilar: true,
                        ),
                      )
                    : null,
            body: nav,
          ),
          routes: [
            GoRoute(
              path: RutaApp.paciente.path,
              name: RutaApp.paciente.name,
              builder: (_, _) => Scaffold(
                body: SafeArea(
                  child: InicioPacienteMovilView(
                    repositorio: repo,
                    novedades: novedades,
                    // MISMO reloj fijo que el mock: la segmentación
                    // próximas/pasadas del portal es determinista (la demo
                    // MS-74921 del 4/11 es «próxima» contra el reloj fijo,
                    // nunca contra `DateTime.now()` real).
                    ahora: relojFijo,
                  ),
                ),
              ),
            ),
            // Pestaña «Reservas» (ETA 2/4 del plan móvil 10): página
            // completa con el VM AUTÓNOMO (`MisReservasMovilViewModel
            // .autonomo`): UNA consulta `obtenerReservasPaciente` +
            // segmentación F4 — SIN semillas del portal (la hoja murió).
            GoRoute(
              path: RutaApp.pacienteReservas.path,
              name: RutaApp.pacienteReservas.name,
              builder: (_, _) => Scaffold(
                body: SafeArea(
                  child: ReservasMovilView(
                    repositorio: repo,
                    ahora: relojFijo,
                  ),
                ),
              ),
            ),
            GoRoute(
              path: RutaApp.pacienteReservarOrden.path,
              name: RutaApp.pacienteReservarOrden.name,
              builder: (context, _) => Scaffold(
                body: SafeArea(
                  child: ReservarOrdenMovilView(
                    repositorio: repo,
                    // MISMO wiring que la rama móvil de
                    // `crearRutasPaciente` (M4.1 del plan «botón atrás»):
                    // apila FUERA de la cota a propósito, el back de la
                    // confirmación vuelve al wizard con su estado y los
                    // botones de la confirmación son resets que
                    // normalizan el stack.
                    alConfirmar: (datos) => abrirPantallaMovil(
                      context,
                      RutaApp.pacienteReservaConfirmada,
                      extra: datos,
                      apilar: true,
                    ),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: RutaApp.pacienteReservaConfirmada.path,
              name: RutaApp.pacienteReservaConfirmada.name,
              builder: (_, state) => Scaffold(
                body: SafeArea(
                  child: ConfirmacionReservaMovilView(
                    datos: state.extra! as DatosConfirmacionReserva,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.binding.setSurfaceSize(const Size(430, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    // 1) Portal → pestaña Reservas vía el acceso «Mis reservas» (ETA 4:
    //    semántica de TAB por la fachada — irATabMovil = reset+push; la
    //    hoja modal YA NO existe). El URI del provider queda en /paciente
    //    (el goNamed lo fija y el pushNamed no lo toca); el destino REAL
    //    se lee del delegate.
    await tester.ensureVisible(find.text('Mis reservas'));
    await tester.tap(find.text('Mis reservas'));
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.pacienteReservas.name,
    );
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.paciente.path,
    );
    expect(paginasVisiblesDelShell(router), equals(2),
        reason: 'pila de tab no-raíz: exactamente [Inicio, Reservas]');
    // La pestaña se AUTOABASTECE: panel con la seed MS-74921 (una consulta
    // del repo compartido) y el FAB extendido presente.
    expect(find.text('Próximas'), findsOneWidget);
    expect(find.text('Consultorio 3 · Orden MS-74921 · Número 7'),
        findsOneWidget);
    expect(find.byKey(const Key('reservas-fab-crear')), findsOneWidget);

    // 2) FAB «Crear nueva reserva» → wizard APILADO (ETA 3, apilar:true):
    //    la pila queda [Inicio, Reservas, Wizard] = 3 páginas visibles y
    //    el FAB desaparece (el destino REAL es el wizard, no la pestaña).
    await tester.tap(find.byKey(const Key('reservas-fab-crear')));
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.pacienteReservarOrden.name,
    );
    expect(paginasVisiblesDelShell(router), equals(3),
        reason: 'el FAB apila sobre la pestaña (sobre la cota a propósito)');
    expect(find.byKey(const Key('reservas-fab-crear')), findsNothing);
    expect(find.text('Seleccionar especialidad'), findsOneWidget);

    // 3) Cascada demo completa: Terapia → Dr. Fernández → chip 09:00.
    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapia').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dr. Orlando Fernández'));
    await tester.tap(find.text('Dr. Orlando Fernández'));
    await tester.pumpAndSettle();

    // Fecha SIN seeds: `total == capacidadMaxima` ⇒ no hay reservas demo
    // (MS-74921/MS-74922) ese día, así el alta no cae en el 409 duplicado.
    final dias = await repo.horariosDeTurno(turnoTerapia);
    final diaElegido = dias.firstWhere(
      (dia) => dia.total == turnoTerapia.capacidadMaxima,
    );
    final etiquetaDiaElegido = _etiquetaDia(diaElegido);
    await tocarDiaCalendario(tester, diaElegido.fecha);
    expect(find.text(etiquetaDiaElegido), findsOneWidget);
    await tester.ensureVisible(find.text('09:00'));
    await tester.tap(find.text('09:00'));
    await tester.pumpAndSettle();

    // Resumen de la elección encima del botón (mockup), derivado del slot.
    final horarioElegido = diaElegido.grupos
        .expand((grupo) => grupo.horarios)
        .firstWhere((horario) => horario.hora == '09:00');
    expect(
      find.text(
        '${fechaLarga(horarioElegido.fecha)}, '
        '${horaCorta(horarioElegido.fechaHora)}',
      ),
      findsOneWidget,
    );

    // Confirmar → la confirmación con el código/número del correlativo
    // demo, leídos del repo compartido (no literales). Wizard→confirmación
    // APILA con la fachada (apilar:true, fuera de la cota): pila
    // [Inicio, Reservas, Wizard, Conf] = 4 páginas.
    await tester.ensureVisible(find.text('Confirmar Reserva'));
    await tester.tap(find.text('Confirmar Reserva'));
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.pacienteReservaConfirmada.name,
    );
    expect(paginasVisiblesDelShell(router), equals(4));
    expect(find.text('¡Reserva Confirmada!'), findsOneWidget);

    final historialTrasAlta = await repo.obtenerReservasPaciente(
      pacienteDemoId,
    );
    final reservaNueva = historialTrasAlta.firstWhere(
      (reserva) => reserva.id == semilla.idPrimeraReservaNueva,
    );
    final vistaNueva =
        VistaReserva(reservaNueva, turnos: turnos, catalogo: catalogo);
    expect(find.text('Código: #${vistaNueva.codigo}'), findsOneWidget);
    expect(find.text('Confirmada'), findsOneWidget);
    expect(find.text('${reservaNueva.numeroEnTurno}'), findsOneWidget);

    // 4) «Nueva Reserva» (ETA 4): la vista reproduce el patrón
    //    reset+apilar de la fachada — goNamed(paciente) +
    //    pushNamed(pacienteReservarOrden) ⇒ pila FRESCA y normalizada
    //    [Inicio, Wizard] = 2 páginas (un goNamed al wizard a secas
    //    dejaría `[Wizard]` sin Inicio: el back cerraría la app). El URI
    //    queda en /paciente (goNamed) — el push imperativo NO lo toca.
    await tester.ensureVisible(find.text('Nueva Reserva'));
    await tester.tap(find.text('Nueva Reserva'));
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.paciente.path,
    );
    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.pacienteReservarOrden.name,
    );
    expect(paginasVisiblesDelShell(router), equals(2),
        reason: 'el reset normaliza: pila [Inicio, Wizard], sin pestaña '
            'ni confirmación fantasma');
    // Wizard FRESCO: selección en cero (ninguna sección de la cascada).
    expect(find.text('Seleccionar especialidad'), findsOneWidget);
    expect(find.text('Horarios disponibles'), findsNothing);
    // El portal sigue vivo DEBAJO (la base del reset; offstage).
    expect(
      find.text('¿Qué necesitás hacer?', skipOffstage: false),
      findsOneWidget,
    );

    // 5) Re-entrada a la cascada del wizard fresco: Fix review F1 — la
    //    re-entrada ya NO ofrece el slot reservado; los horarios libres
    //    del médico y del día bajan en uno respecto del seed.
    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapia').last);
    await tester.pumpAndSettle();
    final diasTrasAlta = await repo.horariosDeTurno(turnoTerapia);
    final totalLibres = diasTrasAlta.fold<int>(
      0,
      (total, dia) => total + dia.total,
    );
    expect(
      find.text(
        '${turnoTerapia.nombreConsultorio} · '
        '$totalLibres${TextosReservaOrden.sufijoHorariosLibres}',
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Dr. Orlando Fernández'));
    await tester.tap(find.text('Dr. Orlando Fernández'));
    await tester.pumpAndSettle();
    final diaTrasAlta = diasTrasAlta.firstWhere(
      (dia) => _mismaFecha(dia.fecha, diaElegido.fecha),
    );
    await tocarDiaCalendario(tester, diaElegido.fecha);
    expect(find.text(_etiquetaDia(diaTrasAlta)), findsOneWidget);
    expect(find.text(etiquetaDiaElegido), findsNothing);

    // 6) Back de Android desde el wizard: aterriza en Inicio (la base del
    //    reset) y el portal RECARGA su snapshot al recobrar visibilidad
    //    (didPopNext): «Tu próxima consulta» sigue mostrando la seed más
    //    cercana (MS-74921) — la garantía §2.7 pasa por recarga.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.paciente.path,
    );
    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.paciente.name,
    );
    expect(paginasVisiblesDelShell(router), equals(1));
    final historialPortal = await repo.obtenerReservasPaciente(
      pacienteDemoId,
    );
    final hoyPortal = relojFijo();
    final hoySolo = DateTime(
      hoyPortal.year,
      hoyPortal.month,
      hoyPortal.day,
    );
    final proximas = [
      for (final reserva in historialPortal)
        if (reserva.estado == EstadoReserva.RESERVADO &&
            !reserva.fecha.isBefore(hoySolo))
          reserva,
    ]..sort((a, b) => a.fecha.compareTo(b.fecha));
    final proxima = VistaReserva(
      proximas.first,
      turnos: turnos,
      catalogo: catalogo,
    );
    await tester.ensureVisible(find.text('CONSULTA AGENDADA'));
    expect(find.text(proxima.lugar), findsOneWidget);

    // 7) «Mis reservas» → pestaña Reservas: el VM autónomo re-monta leyendo
    //    el MISMO repo compartido — la reserva NUEVA del wizard entra en
    //    «Próximas» (antes de la ETA 4 esta garantía se verificaba sobre
    //    la hoja del portal; hoy la pestaña es la que muestra el listado).
    await tester.ensureVisible(find.text('Mis reservas'));
    await tester.tap(find.text('Mis reservas'));
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.pacienteReservas.name,
    );
    expect(find.text('Próximas'), findsOneWidget);
    expect(find.text(proxima.lugar), findsOneWidget,
        reason: 'la seed más cercana sigue en «Próximas» de la pestaña');
    expect(find.text(vistaNueva.lugar), findsOneWidget,
        reason: 'la reserva NUEVA del wizard aterriza en «Próximas» de la '
            'pestaña — misma instancia del repo compartido');
    expect(tester.takeException(), isNull);
  });
}
