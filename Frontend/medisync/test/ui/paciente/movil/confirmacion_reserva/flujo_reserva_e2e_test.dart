import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/datos_demo_paciente.dart';
import 'package:medisync/data/repositories/datos_demo_reserva.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/confirmacion_reserva/confirmacion_reserva_movil_view.dart';
import 'package:medisync/ui/paciente/movil/inicio/inicio_paciente_movil_view.dart';
import 'package:medisync/ui/paciente/movil/presentacion_reserva.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/componentes/fechas_es.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/reservar_orden_movil_view.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/textos_reserva_orden.dart';
import 'package:medisync/ui/paciente/reservar_orden/reservar_orden_view_model.dart';

/// Misma segmentación que hace el portal (`InicioPacienteMovilViewModel`):
/// próximas = RESERVADO con fecha de hoy o posterior, asc por fecha. Se
/// replica con el reloj REAL porque es el que usa la vista para separar
/// próximas/pasadas; los seeds demo se resuelven contra ese mismo reloj.
List<VistaReserva> _proximasDelPortal(
  List<Reserva> historial, {
  required List<TurnoReservable> turnos,
  required CatalogoReserva catalogo,
}) {
  final hoy = DateTime.now();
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

/// Etiqueta del acordeón de fechas del wizard (`AcordeonHorariosMovil`):
/// «Miércoles 18 de noviembre · 12 horarios».
String _etiquetaDia(DiaDisponible dia) =>
    '${nombreDiaSemana(dia.fecha)} ${fechaLargaSinAnio(dia.fecha)} · '
    '${dia.total}'
    '${dia.total == 1 ? TextosReservaOrden.sufijoDiaSingular : TextosReservaOrden.sufijoDiaPlural}';

bool _mismaFecha(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Flujo E2E del wiring M4 con el mock real (plan móvil 2 §2.7, M1.4 del
/// plan Móvil 4): el portal y el wizard COMPARTEN la MISMA instancia del
/// `ReservaRepoMock`, así que lo reservado aparece en «Mis reservas» del
/// portal (la ocupación viva de la agenda es la lectura directa del mismo
/// estado). La confirmación navega con el paquete `DatosConfirmacionReserva`
/// (extra), igual que la web.
///
/// Determinismo: los seeds demo (`DatosDemoReserva`) resuelven sus fechas
/// relativas al reloj, y el portal segmenta con el reloj real. Por eso el
/// test usa el repo por defecto (mismo reloj) y DERIVA del seed/estado del
/// repo la fecha libre, la reserva nueva y los textos esperados — nunca
/// literales de fecha/número que envejezcan.
void main() {
  testWidgets('Wizard → reserva → confirmación → portal con la nueva reserva',
      (tester) async {
    // Repo default: seeds y horizonte relativos al reloj REAL, el mismo que
    // usa el portal para separar próximas/pasadas.
    final repo = ReservaRepoMock();
    final semilla = DatosDemoReserva.demo();
    final catalogo = await repo.cargarCatalogo();
    final turnos = await repo.listarTurnosHabilitados();
    final turnoTerapia = turnos.firstWhere(
      (turno) => turno.nombreMedico == 'Dr. Orlando Fernández',
    );
    final novedades = NovedadesViewModel();
    addTearDown(novedades.dispose);
    final router = GoRouter(
      initialLocation: RutaApp.paciente.path,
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
                alConfirmar: (datos) => context.goNamed(
                  RutaApp.pacienteReservaConfirmada.name,
                  extra: datos,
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
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.pacienteReservarOrden.path,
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
    await tester.ensureVisible(find.text(etiquetaDiaElegido));
    await tester.tap(find.text(etiquetaDiaElegido));
    await tester.pumpAndSettle();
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
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.pacienteReservaConfirmada.path,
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

    // 4) «Ir al Inicio»: el portal compartiendo el mock ya ve la reserva.
    await tester.ensureVisible(find.text('Ir al Inicio'));
    await tester.tap(find.text('Ir al Inicio'));
    await tester.pumpAndSettle();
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
      turnos: turnos,
      catalogo: catalogo,
    );
    final proxima = proximas.first;
    await tester.ensureVisible(find.text('CONSULTA AGENDADA'));
    expect(find.text(proxima.lugar), findsOneWidget);

    // …y la hoja «Mis reservas» incluye la NUEVA (próxima orden agendada
    // por el wizard en la MISMA instancia del mock).
    await tester.ensureVisible(find.text('Mis reservas'));
    await tester.tap(find.text('Mis reservas'));
    await tester.pumpAndSettle();
    expect(find.text(vistaNueva.lugar), findsOneWidget);
    expect(find.text(proxima.lugar), findsNWidgets(2));

    // 5) Volver al wizard («Nueva Reserva» equivalente por el portal):
    //    arranca EN LIMPIO Y con la ocupación VIVA del mock compartido.
    await tester.tap(find.text('Reservar orden').last);
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.pacienteReservarOrden.path,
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
    expect(find.text(_etiquetaDia(diaTrasAlta)), findsOneWidget);
    expect(find.text(etiquetaDiaElegido), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
