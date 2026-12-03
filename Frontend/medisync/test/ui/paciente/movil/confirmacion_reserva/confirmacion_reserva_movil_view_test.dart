import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/datos_demo_reserva.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/confirmacion_reserva/confirmacion_reserva_movil_view.dart';
import 'package:medisync/ui/paciente/reservar_orden/reservar_orden_view_model.dart';

/// Tests widget de la pantalla «¡Reserva Confirmada!» móvil (plan móvil 2
/// M4, M1.4 del plan Móvil 4): render con el paquete
/// `DatosConfirmacionReserva` que NAVEGA CON LOS DATOS (extra, sin releer
/// del repo) y sus acciones. El ticket se arma desde la `Reserva` del 201 +
/// contexto del wizard (turno → médico/especialidad/consultorio).
void main() {
  DatosConfirmacionReserva datosFija({
    int numero = 7,
    bool conPaciente = true,
  }) =>
      DatosConfirmacionReserva(
        // Reserva del 201 (demo, id correlativo; el código del ticket es el
        // formato de presentación MS-<id>).
        reserva: Reserva(
          id: 74990,
          turnoId: 1,
          fecha: DateTime(2026, 11, 18),
          numeroEnTurno: numero,
          estado: EstadoReserva.RESERVADO,
          medicoId: 1,
          especialidadId: 1,
          pacienteId: 1,
        ),
        // Contexto del wizard: la hora del horario elegido + nombres
        // resueltos por el turno de la cascada.
        horaInicioTurno: '09:00',
        nombreEspecialidad: 'Terapia',
        nombreMedico: 'Dr. Orlando Fernández',
        nombreConsultorio: 'Consultorio 3',
        // Datos del paciente del repo (demo → triplete completo; null →
        // el bloque se oculta).
        datosPaciente: conPaciente ? DatosDemoReserva.pacienteDemo : null,
      );

  /// Router mínimo de prueba: la confirmación UNPACKS el `extra` como la
  /// ruta real; los destinos de las acciones son marcadores.
  GoRouter routerTestigo() => GoRouter(
    routes: [
      GoRoute(
        path: RutaApp.paciente.path,
        name: RutaApp.paciente.name,
        builder: (_, _) =>
            const Scaffold(body: Text('Portal del paciente (e2e)')),
      ),
      GoRoute(
        path: RutaApp.pacienteReservarOrden.path,
        name: RutaApp.pacienteReservarOrden.name,
        builder: (_, _) =>
            const Scaffold(body: Text('Wizard fresco (selección en cero)')),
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

  /// Monta el app y navega a la confirmación con el extra como haría la
  /// ruta real; devuelve el router para las aserciones de navegación.
  Future<GoRouter> montar(
    WidgetTester tester, {
    required DatosConfirmacionReserva datos,
  }) async {
    final router = routerTestigo();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    router.goNamed(RutaApp.pacienteReservaConfirmada.name, extra: datos);
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('Render completo del mockup con el paquete navegado',
      (tester) async {
    await montar(tester, datos: datosFija());

    // Encabezado: check verde + título + subtítulo + badge de código.
    expect(find.text('¡Reserva confirmada!'), findsOneWidget);
    expect(
      find.text('Tu consulta médica fue agendada correctamente.'),
      findsOneWidget,
    );
    expect(find.text('Código: #MS-74990'), findsOneWidget);
    expect(find.bySemanticsLabel('Reserva confirmada'), findsOneWidget);

    // Bloque «Datos del Paciente» (viene del repo por el paquete; el demo
    // trae el triplete completo, SIN hardcodear en la vista).
    expect(find.text('Datos del paciente'), findsOneWidget);
    expect(find.text('Nombre completo'), findsOneWidget);
    expect(find.text('Romina Oliveira'), findsOneWidget);
    expect(find.text('Cédula de identidad'), findsOneWidget);
    expect(find.text('4.821.934-2'), findsOneWidget);
    expect(find.text('Correo de contacto'), findsOneWidget);
    expect(find.text('paciente@medisync.com'), findsOneWidget);

    // Bloque «Detalles de la Reserva» con los datos de la reserva.
    expect(find.text('Detalles de la reserva'), findsOneWidget);
    expect(find.text('Especialidad'), findsOneWidget);
    expect(find.text('Terapia'), findsOneWidget);
    expect(find.text('Médico'), findsOneWidget);
    expect(find.text('Dr. Orlando Fernández'), findsOneWidget);
    expect(find.text('Día y hora'), findsOneWidget);
    // `formatearReservaTurno` del mockup con la hora de la franja.
    expect(
      find.text('Miércoles 18 de noviembre de 2026, 09:00'),
      findsOneWidget,
    );
    expect(find.text('Estado'), findsOneWidget);
    // Etiqueta del estado del contrato (RESERVADO → «Confirmada»).
    expect(find.text('Confirmada'), findsOneWidget);
    expect(find.text('Consultorio'), findsOneWidget);
    expect(find.text('Consultorio 3'), findsOneWidget);
    expect(find.text('Número de atención'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);

    // Nota informativa de ventanilla (15 minutos).
    expect(
      find.text(
        'Guarda el código #MS-74990 y preséntalo en ventanilla '
        'al menos 15 minutos antes de la consulta.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sin datos del paciente: el bloque se oculta (sin «Sin dato»)',
      (tester) async {
    await montar(tester, datos: datosFija(conPaciente: false));

    expect(find.text('Datos del paciente'), findsNothing);
    expect(find.text('Sin dato'), findsNothing);
    expect(find.text('Detalles de la reserva'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      '«Nueva Reserva» deja la pila [Inicio, Wizard] fresca (reset+apilar) '
      'y «Ir al Inicio» resetea al portal', (tester) async {
    final router = await montar(tester, datos: datosFija());

    // ETA 4 (plan móvil 10): el wizard ya NO es pestaña; un goNamed a la
    // ruta del wizard a secas dejaría la pila `[Wizard]` sin Inicio (el
    // back cerraría la app). La vista reproduce el patrón reset+apilar de
    // la fachada: goNamed(paciente) + pushNamed(pacienteReservarOrden).
    await tester.ensureVisible(find.text('Nueva reserva'));
    await tester.tap(find.text('Nueva reserva'));
    await tester.pumpAndSettle();

    // GEOMETRÍA congelada: 2 matches — Inicio (leaf del goNamed) debajo y
    // el match imperativo del wizard encima ⇒ back desde el wizard →
    // Inicio (nunca cierre del app). El URI del provider queda en
    // /paciente (el goNamed lo fijó y el pushNamed no lo actualiza); el
    // destino REAL se lee del delegate.
    final config = router.routerDelegate.currentConfiguration;
    expect(config.matches.length, equals(2));
    // En un router SIN shell, la pila es la lista top-level: base = el
    // leaf no-imperativo del goNamed; tope = el match imperativo del push.
    final base = config.matches.first;
    expect(base, isA<RouteMatch>());
    expect((base as RouteMatch).route.name, RutaApp.paciente.name);
    expect(config.last.route.name, RutaApp.pacienteReservarOrden.name);
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.paciente.path,
    );
    expect(find.text('Wizard fresco (selección en cero)'), findsOneWidget);
    expect(find.byType(ConfirmacionReservaMovilView), findsNothing);
    expect(
      tester.element(find.text('Wizard fresco (selección en cero)')).canPop(),
      isTrue,
      reason: 'pila [Inicio, Wizard]: el back desanda a Inicio',
    );

    // De vuelta a la confirmación (una nueva reserva lleva su ticket).
    router.goNamed(
      RutaApp.pacienteReservaConfirmada.name,
      extra: datosFija(numero: 1),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ConfirmacionReservaMovilView>(
            find.byType(ConfirmacionReservaMovilView),
          )
          .datos
          .reserva
          .numeroEnTurno,
      1,
    );

    await tester.ensureVisible(find.text('Ir al inicio'));
    await tester.tap(find.text('Ir al inicio'));
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.paciente.path,
    );
    expect(find.text('Portal del paciente (e2e)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final ancho in [320.0, 430.0]) {
    testWidgets('La confirmación no se desborda en $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await montar(tester, datos: datosFija());
      await tester.ensureVisible(find.text('Ir al inicio'));
      expect(tester.takeException(), isNull);
    });
  }
}
