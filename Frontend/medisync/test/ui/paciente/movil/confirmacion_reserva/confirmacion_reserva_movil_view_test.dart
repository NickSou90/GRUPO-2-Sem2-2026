import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/domain/models/reserva_paciente.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/confirmacion_reserva/confirmacion_reserva_movil_view.dart';

/// Tests widget de la pantalla «¡Reserva Confirmada!» móvil (plan móvil 2
/// M4, mockup `Paciente/movil/Confirmacion_Reserva`): render con la reserva
/// que NAVEGA con los datos (extra, sin releer del repo) y sus acciones.
void main() {
  ReservaPaciente reservaFija({int numero = 7}) => ReservaPaciente(
    id: 'MS-C0DE0A50',
    turnoId: 'turno-1',
    pacienteId: 'pac-01',
    medico: 'Dr. Orlando Fernández',
    especialidad: 'Terapia',
    consultorio: 'Consultorio 3',
    fecha: DateTime(2026, 11, 18, 9),
    numero: numero,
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
              reserva: state.extra! as ReservaPaciente,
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
    required ReservaPaciente reserva,
  }) async {
    final router = routerTestigo();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    router.goNamed(RutaApp.pacienteReservaConfirmada.name, extra: reserva);
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('Render completo del mockup con la reserva navegada',
      (tester) async {
    await montar(tester, reserva: reservaFija());

    // Encabezado: check verde + título + subtítulo + badge de código.
    expect(find.text('¡Reserva Confirmada!'), findsOneWidget);
    expect(
      find.text('Tu consulta médica fue agendada correctamente.'),
      findsOneWidget,
    );
    expect(find.text('Código: #MS-C0DE0A50'), findsOneWidget);
    expect(find.bySemanticsLabel('Reserva confirmada'), findsOneWidget);

    // Bloque «Datos del Paciente» (el nombre viene del demo centralizado;
    // cédula/correo sin fuente en esta fase → «Sin dato», como el mock).
    expect(find.text('Datos del Paciente'), findsOneWidget);
    expect(find.text('Nombre completo'), findsOneWidget);
    expect(find.text('Romina Oliveira'), findsOneWidget);
    expect(find.text('Cédula de Identidad'), findsOneWidget);
    expect(find.text('Email de contacto'), findsOneWidget);
    expect(find.text('Sin dato'), findsNWidgets(2));

    // Bloque «Detalles de la Reserva» con los datos de la reserva.
    expect(find.text('Detalles de la Reserva'), findsOneWidget);
    expect(find.text('Especialidad'), findsOneWidget);
    expect(find.text('Terapia'), findsOneWidget);
    expect(find.text('Médico'), findsOneWidget);
    expect(find.text('Dr. Orlando Fernández'), findsOneWidget);
    expect(find.text('Día y Hora'), findsOneWidget);
    // `formatearReservaTurno` del mockup con la hora de la franja.
    expect(
      find.text('Miércoles 18 de noviembre de 2026, 09:00'),
      findsOneWidget,
    );
    expect(find.text('Estado'), findsOneWidget);
    expect(find.text('Confirmada'), findsOneWidget);
    expect(find.text('Consultorio'), findsOneWidget);
    expect(find.text('Consultorio 3'), findsOneWidget);
    expect(find.text('Número de atención'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);

    // Nota informativa de ventanilla (30 minutos del mockup).
    expect(
      find.text(
        'Guardá el código #MS-C0DE0A50 y presentalo en ventanilla '
        'al menos 30 minutos antes de la consulta.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('«Nueva Reserva» vuelve al wizard y «Ir al Inicio» al portal',
      (tester) async {
    final router = await montar(tester, reserva: reservaFija());

    await tester.ensureVisible(find.text('Nueva Reserva'));
    await tester.tap(find.text('Nueva Reserva'));
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.pacienteReservarOrden.path,
    );
    expect(find.text('Wizard fresco (selección en cero)'), findsOneWidget);
    expect(find.byType(ConfirmacionReservaMovilView), findsNothing);

    // De vuelta a la confirmación (una nueva reserva lleva su ticket).
    router.goNamed(
      RutaApp.pacienteReservaConfirmada.name,
      extra: reservaFija(numero: 1),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ConfirmacionReservaMovilView>(
            find.byType(ConfirmacionReservaMovilView),
          )
          .reserva
          .numero,
      1,
    );

    await tester.ensureVisible(find.text('Ir al Inicio'));
    await tester.tap(find.text('Ir al Inicio'));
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
      await montar(tester, reserva: reservaFija());
      await tester.ensureVisible(find.text('Ir al Inicio'));
      expect(tester.takeException(), isNull);
    });
  }
}
