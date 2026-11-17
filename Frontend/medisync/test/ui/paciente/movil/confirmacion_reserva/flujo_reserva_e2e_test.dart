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
import 'package:medisync/ui/paciente/reservar_orden/componentes/calendario_disponibilidad.dart';
import 'package:medisync/ui/paciente/reservar_orden/reservar_orden_view_model.dart';

/// Reloj fijo compartido por TODO el test (repo, semillas demo, portal y
/// segmentación de próximas): si delegamos en `DateTime.now()` real, el reloj
/// fijo de la vista (2026-11-01 08:00) y el de los seeds relativos se
/// DESINCRONIZARÍAN y la tarjeta elegida por el portal dejaría de coincidir
/// con `proximas.first`. (Mismo reloj que `inicio_paciente_movil_view_test`.)
DateTime relojFijo() => DateTime(2026, 11, 1, 8);

/// Misma segmentación que hace el portal (`InicioPacienteMovilViewModel`):
/// próximas = RESERVADO con fecha de hoy o posterior, asc por fecha. Se
/// replica con el MISMO reloj fijo inyectado a la vista y al repo; los seeds
/// demo (`DatosDemoReserva.demo`) se resuelven contra ese mismo reloj, así
/// que la segmentación coincide exactamente con la que pinta el portal.
List<VistaReserva> _proximasDelPortal(
  List<Reserva> historial, {
  required DateTime Function() ahora,
  required List<TurnoReservable> turnos,
  required CatalogoReserva catalogo,
}) {
  final hoy = ahora();
  final hoySolo = DateTime(hoy.year, hoy.month, hoy.day);
  final proximas = <Reserva>[
    for (final reserva in historial)
      if (reserva.estado == EstadoReserva.RESERVADO &&
          !reserva.fecha.isBefore(hoySolo))
        reserva,
  ]..sort((a, b) => a.fecha.compareTo(b.fecha));
  return [
    for (final reserva in proximas)
      VistaReserva(reserva, turnos: turnos, catalogo: catalogo),
  ];
}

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
/// plan Móvil 4): el portal y el wizard COMPARTEN la MISMA instancia del
/// `ReservaRepoMock`, así que lo reservado aparece en «Mis reservas» del
/// portal (la ocupación viva de la agenda es la lectura directa del mismo
/// estado). La confirmación navega con el paquete `DatosConfirmacionReserva`
/// (extra), igual que la web.
///
/// GEOMETRÍA (M2-M4 del plan «botón atrás»): las rutas van dentro de un
/// `ShellRoute` mínimo EQUIVALENTE EN ESTRUCTURA al de `crearRutasPaciente`
/// (mismo patrón del harness de `test/routing/navegacion_movil_test.dart`)
/// porque YA toda la navegación del flujo va por la fachada: sin shell,
/// el push del portal→wizard dejaría al portal vivo debajo y el reset de
/// «Ir al Inicio» REUTILIZARÍA esa instancia con el VM ya cargado (no vería
/// la reserva nueva). Ese gap se resuelve con la decisión (a): el portal es
/// `RouteAware` y recarga su VM al recobrar visibilidad (`didPopNext`,
/// observador montado con `observers:[observadorRutasApp]` AMBOS routers —
/// el de acá y el real de `crearAppRouter`); el test de abajo lo verifica
/// END-TO-END.
///
/// Determinismo: los seeds demo (`DatosDemoReserva`) resuelven sus fechas
/// relativas al reloj, y el portal segmenta con ese mismo reloj fijo
/// (`relojFijo`, 2026-11-01 08:00), inyectado en repo, semillas y vista —
/// nunca `DateTime.now()` real. El test DERIVA del seed/estado del repo la
/// fecha libre, la reserva nueva y los textos esperados — nunca literales de
/// fecha/número que envejezcan.
void main() {
  testWidgets('Wizard → reserva → confirmación → portal con la nueva reserva',
      (tester) async {
    // Repo + semillas con el MISMO reloj fijo que la vista: la segmentación
    // próximas/pasadas del portal es determinista (con el reloj fijo las
    // semillas demo quedan el miércoles 4/11 y el miércoles 11/11, ambas
    // «a futuro»).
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
      // Decisión (a) del gap §2.7: el portal recarga con `RouteAware` al
      // recobrar visibilidad — el router de prueba monta el MISMO
      // observador global que el app real (`crearAppRouter`).
      observers: [observadorRutasApp],
      routes: [
        // ShellRoute mínimo: el portal y sus destinos viven en el Navigator
        // del shell, igual que `crearRutasPaciente` (los page-builders de
        // cada ruta ya traen su propio Scaffold + SafeArea del harness
        // original — solo se los mete dentro del shell).
        ShellRoute(
          builder: (context, state, nav) => nav,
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
                    ahora: () => DateTime(2026, 11, 1, 8),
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
                    // botones de la confirmación son resets (goNamed) que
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

    // 1) Portal → wizard vía el atajo principal («Reservar orden»).
    await tester.ensureVisible(find.text('Reservar orden'));
    await tester.tap(find.text('Reservar orden'));
    await tester.pumpAndSettle();
    // El atajo va por la FACHADA (M3.1: abrirPantallaMovil = pushNamed) y
    // el URI del provider NO refleja push imperativo — se lee la ruta
    // activa del delegate. El destino esperado sigue EXACTO.
    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.pacienteReservarOrden.name,
    );
    expect(find.text('Seleccionar especialidad'), findsOneWidget);

    // 2) Cascada demo completa: Terapia → Dr. Fernández → chip 09:00.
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

    // 3) Confirmar → la confirmación con el código/número del correlativo
    //    demo, leídos del repo compartido (no literales).
    await tester.ensureVisible(find.text('Confirmar Reserva'));
    await tester.tap(find.text('Confirmar Reserva'));
    await tester.pumpAndSettle();
    // Wizard→confirmación APILA con la fachada (M4.1: pushNamed con
    // apilar:true, fuera de la cota): el URI del provider NO se actualiza;
    // la ruta activa va por la configuración del delegate (destino EXACTO).
    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.pacienteReservaConfirmada.name,
    );
    expect(find.text('¡Reserva Confirmada!'), findsOneWidget);

    final historialTrasAlta =
        await repo.obtenerReservasPaciente(pacienteDemoId);
    final reservaNueva = historialTrasAlta.firstWhere(
      (reserva) => reserva.id == semilla.idPrimeraReservaNueva,
    );
    final vistaNueva =
        VistaReserva(reservaNueva, turnos: turnos, catalogo: catalogo);
    expect(find.text('Código: #${vistaNueva.codigo}'), findsOneWidget);
    expect(find.text('Confirmada'), findsOneWidget);
    expect(find.text('${reservaNueva.numeroEnTurno}'), findsOneWidget);

    // 4) «Ir al Inicio»: reset que vuelve sobre el portal VIVO — y el portal
    //    RECARGA su snapshot al recobrar visibilidad (gap §2.7, ver el
    //    comment de la hoja de abajo).
    await tester.ensureVisible(find.text('Ir al Inicio'));
    await tester.tap(find.text('Ir al Inicio'));
    await tester.pumpAndSettle();
    // Reset con goNamed directo (los botones de la confirmación NO pasan
    // por la fachada): el URI del provider sí se actualiza — aserción
    // estricta intacta.
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.paciente.path,
    );

    // Próximas derivadas del estado real del repo + el mismo corte temporal
    // del portal (MS-74921, el seed más cercano, sigue a futuro).
    final historialPortal =
        await repo.obtenerReservasPaciente(pacienteDemoId);
    final proximas = _proximasDelPortal(
      historialPortal,
      ahora: relojFijo,
      turnos: turnos,
      catalogo: catalogo,
    );
    final proxima = proximas.first;
    await tester.ensureVisible(find.text('CONSULTA AGENDADA'));
    expect(find.text(proxima.lugar), findsOneWidget);

    // …y la hoja «Mis reservas» comparte el mock del portal.
    await tester.ensureVisible(find.text('Mis reservas'));
    await tester.tap(find.text('Mis reservas'));
    await tester.pumpAndSettle();

    // DECISIÓN DEL MANTENEDOR (a) — el gap de arriba queda RESUELTO (plan
    // móvil 2 §2.7, plan «botón atrás» post-M2-M4): el portal re-carga su
    // VM cuando vuelve a la cima (RouteAware con `didPopNext` sobre el
    // `observadorRutasApp` que ambos routers móntan en `observers`). Con la
    // fachada, el portal→wizard es pushNamed ⇒ el portal queda VIVO debajo
    // del stack (comportamiento congelado en M1.2, página offstage) y el
    // reset «Ir al Inicio» (goNamed) NO re-monta esa página: el Navigator
    // del shell REUTILIZA la instancia base (el page-diff conserva la
    // página de abajo), cuyo VM cargó su snapshot ANTES de la reserva. La
    // recarga en `didPopNext` re-lee el MISMO repo compartido y el snapshot
    // agotado desaparece: la garantía §2.7 («lo reservado aparece en Mis
    // reservas del portal») pasa de NUEVO por recarga, sin depender del
    // artefacto del re-monte (que había antes de la fachada). La
    // alternativa (b) — aceptar el snapshot y documentar la garantía al
    // re-monte — queda DESCARTADA.
    expect(
      find.text(vistaNueva.lugar),
      findsOneWidget,
      reason: 'el portal RECARGA al recobrar visibilidad (didPopNext): '
          'la hoja «Mis reservas» muestra la reserva NUEVA del wizard — '
          'decisión (a) del gap §2.7, único widget porque la entrada solo '
          'aparece en la hoja (el card «próxima consulta» del portal muestra '
          'el seed más cercano, que sigue siendo MS-74921)',
    );
    expect(find.text(proxima.lugar), findsNWidgets(2));

    // 5) Volver al wizard («Nueva Reserva» equivalente por el portal):
    //    arranca EN LIMPIO Y con la ocupación VIVA del mock compartido.
    await tester.tap(find.text('Reservar orden').last);
    await tester.pumpAndSettle();
    // El pie de la hoja va por la FACHADA con el router capturado (M3.3:
    // abrirPantallaMovilEn = pushNamed tras el pop del sheet) — el URI del
    // provider NO se actualiza; la ruta activa va por el delegate.
    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.pacienteReservarOrden.name,
    );
    // Selección en cero: ninguna sección de la cascada abierta.
    expect(find.text('Seleccionar especialidad'), findsOneWidget);
    expect(find.text('Horarios disponibles'), findsNothing);

    // Fix review F1: la re-entrada ya NO ofrece el slot reservado — los
    // horarios libres del médico y del día bajan en uno respecto del seed.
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
    expect(tester.takeException(), isNull);
  });
}
