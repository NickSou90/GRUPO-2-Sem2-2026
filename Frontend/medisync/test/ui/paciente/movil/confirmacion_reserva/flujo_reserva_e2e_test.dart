import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/datos_demo_disponibilidad.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/domain/models/reserva_paciente.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/confirmacion_reserva/confirmacion_reserva_movil_view.dart';
import 'package:medisync/ui/paciente/movil/inicio/inicio_paciente_movil_view.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/reservar_orden_movil_view.dart';

/// Flujo E2E del wiring M4 con el mock real (plan móvil 2 §2.7): el portal
/// y el wizard COMPARTEN la MISMA instancia de `ReservaRepoMock`, así que
/// lo reservado aparece en «Mis reservas» del portal sin releer repos.
/// La confirmación navega con el objeto `ReservaPaciente` (extra).
void main() {
  testWidgets('Wizard → reserva → confirmación → portal con la nueva reserva',
      (tester) async {
    // Reloj y generador de código fijos: el alta queda determinista.
    DateTime reloj() => DateTime(2026, 11, 1, 8);
    final repo = ReservaRepoMock(ahora: reloj, generarCodigo: () => 'C0DE0A50');
    // Wiring del Fix review F1: la agenda del wizard LEE el estado vivo del
    // mock compartido (misma ocupación que el alta).
    final disponibilidad = DisponibilidadDemo(
      ahora: reloj,
      ocupadasViva: () => repo.reservasActuales,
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
                disponibilidad: disponibilidad,
                alConfirmar: (reserva) => context.goNamed(
                  RutaApp.pacienteReservaConfirmada.name,
                  extra: reserva,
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
                reserva: state.extra! as ReservaPaciente,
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
    // Fecha SIN seeds del mock (el 4/11 y el 11/11 quedarían ocupados por
    // las demo MS-74921/MS-74922 del mismo turno: 409 duplicado real del
    // contrato — conveniente para la recorrida de errores, no para el feliz).
    await tester.ensureVisible(
      find.text('Miércoles 18 de noviembre · 12 horarios'),
    );
    await tester.tap(find.text('Miércoles 18 de noviembre · 12 horarios'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('09:00'));
    await tester.tap(find.text('09:00'));
    await tester.pumpAndSettle();
    // Resumen de la elección encima del botón (mockup) con la franja 09:00
    // del 18/11.
    expect(
      find.text('Miércoles 18 de noviembre de 2026, 09:00'),
      findsOneWidget,
    );

    // 3) Confirmar → la confirmación con el código determinista.
    await tester.ensureVisible(find.text('Confirmar Reserva'));
    await tester.tap(find.text('Confirmar Reserva'));
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.pacienteReservaConfirmada.path,
    );
    expect(find.text('¡Reserva Confirmada!'), findsOneWidget);
    expect(find.text('Código: #MS-C0DE0A50'), findsOneWidget);
    expect(find.text('Confirmada'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    // 4) «Ir al Inicio»: el portal compartiendo el mock ya ve la reserva.
    await tester.ensureVisible(find.text('Ir al Inicio'));
    await tester.tap(find.text('Ir al Inicio'));
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.paciente.path,
    );
    // El resumen sigue mostrando la demo más próxima (4/11)…
    await tester.ensureVisible(find.text('CONSULTA AGENDADA'));
    expect(find.text('Consultorio 3 · Orden MS-74921 · Número 7'),
        findsOneWidget);
    // …y la hoja «Mis reservas» incluye la NUEVA (próxima orden agendada
    // por el wizard en la MISMA instancia del mock).
    await tester.ensureVisible(find.text('Mis reservas'));
    await tester.tap(find.text('Mis reservas'));
    await tester.pumpAndSettle();
    expect(
      find.text('Consultorio 3 · Orden MS-C0DE0A50 · Número 1'),
      findsOneWidget,
    );
    expect(find.text('Consultorio 3 · Orden MS-74921 · Número 7'),
        findsNWidgets(2));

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

    // Fix review F1: la re-entrada ya NO ofrece el slot reservado —
    // Terapia → Dr. Fernández con 45 horarios libres (46 − 1 del alta)
    // y el 18/11 con 11 horarios.
    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapia').last);
    await tester.pumpAndSettle();
    expect(find.text('Consultorio 3 · 45 horarios libres'), findsOneWidget);
    await tester.ensureVisible(find.text('Dr. Orlando Fernández'));
    await tester.tap(find.text('Dr. Orlando Fernández'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Miércoles 18 de noviembre · 11 horarios'),
    );
    expect(
      find.text('Miércoles 18 de noviembre · 12 horarios'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
