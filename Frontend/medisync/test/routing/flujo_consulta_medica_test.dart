import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/models/agenda.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/medico/otorgar_pase/otorgar_pase_view.dart';
import 'package:medisync/ui/medico/registrar_consulta_medica/registrar_consulta_medica_view.dart';
import 'package:medisync/ui/medico/turnos/agenda_medica.dart';

AgendaMedica agendaDePrueba() => AgendaMedica(
  esDemostracion: true,
  medicoId: 1,
  seleccion: SeleccionAgendaMedica(fecha: DateTime(2026, 10, 26)),
  turnos: const [
    TurnoSemanal(
      id: 10,
      medicoId: 1,
      diaSemana: 'LUNES',
      horaInicio: '09:00',
      horaFin: '10:00',
      estado: EstadoTurno.habilitado,
    ),
    TurnoSemanal(
      id: 20,
      medicoId: 2,
      diaSemana: 'MARTES',
      horaInicio: '11:00',
      horaFin: '12:00',
      estado: EstadoTurno.habilitado,
    ),
  ],
  reservas: [
    ReservaOrden(
      id: 101,
      turnoId: 10,
      fecha: DateTime(2026, 10, 26),
      numero: 1,
      paciente: 'Paciente de prueba A',
      cedulaPaciente: '12345678',
    ),
    ReservaOrden(
      id: 102,
      turnoId: 10,
      fecha: DateTime(2026, 10, 26),
      numero: 2,
      paciente: 'Paciente de prueba B',
      cedulaPaciente: '87654321',
    ),
    ReservaOrden(
      id: 201,
      turnoId: 20,
      fecha: DateTime(2026, 10, 27),
      numero: 1,
    ),
  ],
  especialidades: const [
    Especialidad(
      id: 3,
      nombre: 'Especialidad de prueba',
      descripcion: '',
      requierePase: true,
    ),
  ],
);

Future<void> pulsar(WidgetTester tester, Finder finder) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  for (final ancho in [320.0, 420.0, 768.0, 1280.0]) {
    testWidgets('Turno → consulta → pase conserva paciente y datos en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final agenda = agendaDePrueba();
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.medicoTurnos.path,
        agendaMedica: agenda,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(find.text('Martes 27/10/2026'), findsNothing);
      expect(SeccionMedico.values, contains(SeccionMedico.otorgarPase));
      await pulsar(tester, find.widgetWithText(ListTile, 'Lunes 26/10/2026'));
      expect(router.routeInformationProvider.value.uri.path, '/medico/turnos');
      await pulsar(tester, find.text('Paciente de prueba A'));
      expect(find.byType(RegistrarConsultaMedicaView), findsOneWidget);
      expect(find.text('Cédula: 12345678'), findsOneWidget);
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Otorgar pase'),
            )
            .onPressed,
        isNotNull,
      );
      await pulsar(tester, find.widgetWithText(OutlinedButton, 'Otorgar pase'));
      expect(find.byType(OtorgarPaseView), findsNothing);

      // La validación impide habilitar el pase con datos incompletos.
      await pulsar(
        tester,
        find.widgetWithText(FilledButton, 'Confirmar datos de consulta'),
      );
      expect(agenda.borrador(101).validada, isFalse);
      for (var i = 0; i < 4; i++) {
        final campo = find.byType(TextFormField).at(i);
        await tester.ensureVisible(campo);
        await tester.enterText(campo, 'Dato clínico $i');
      }
      await pulsar(
        tester,
        find.widgetWithText(FilledButton, 'Confirmar datos de consulta'),
      );
      expect(agenda.borrador(101).validada, isTrue);
      await pulsar(tester, find.widgetWithText(OutlinedButton, 'Otorgar pase'));
      expect(
        router.routeInformationProvider.value.uri.path,
        '/medico/turnos/10/consultas/101/pase',
      );
      expect(find.byType(OtorgarPaseView), findsOneWidget);
      expect(find.text('Cédula: 12345678'), findsOneWidget);
      expect(find.text('Paciente de prueba B'), findsNothing);

      await pulsar(tester, find.text('Especialidad de prueba'));
      await pulsar(tester, find.text('Derivación a otra especialidad'));
      await pulsar(tester, find.widgetWithText(FilledButton, 'Otorgar pase'));
      expect(agenda.borrador(101).paseValidado, isTrue);
      expect(agenda.borrador(102).paseValidado, isFalse);

      await pulsar(tester, find.text('Volver a la consulta'));
      expect(find.text('Dato clínico 0'), findsOneWidget);
      expect(find.text('Dato clínico 3'), findsOneWidget);
      expect(
        find.text('Hay un pase preparado para esta consulta.'),
        findsOneWidget,
      );
      await pulsar(tester, find.text('Ver pase preparado'));
      expect(find.text('Seleccionada: Especialidad de prueba'), findsOneWidget);
      expect(find.text('Pase preparado para esta consulta.'), findsOneWidget);
      await pulsar(tester, find.text('Volver a la consulta'));
      await pulsar(tester, find.text('Volver a Mis turnos'));
      expect(router.routeInformationProvider.value.uri.path, '/medico/turnos');
      expect(agenda.seleccion.fecha, DateTime(2026, 10, 26));
      expect(agenda.seleccion.diaSeleccionado, DateTime(2026, 10, 26));
      await pulsar(tester, find.text('Paciente de prueba B'));
      expect(find.text('Cédula: 87654321'), findsOneWidget);
      expect(find.text('Dato clínico 0'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final path in [
    '/medico/registrar-consulta',
    '/medico/turnos/20/consultas',
    '/medico/turnos/10/consultas/201',
    '/medico/turnos/10/consultas/999',
    '/medico/turnos/invalido/consultas',
  ]) {
    testWidgets('El acceso sin contexto válido vuelve a Mis turnos: $path', (
      tester,
    ) async {
      final router = crearAppRouter(
        ubicacionInicial: path,
        agendaMedica: agendaDePrueba(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.medicoTurnos.path,
      );
      expect(find.byType(OtorgarPaseView), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Una URL de pase exige confirmar antes los datos de la consulta',
    (tester) async {
      final router = crearAppRouter(
        ubicacionInicial: '/medico/turnos/10/consultas/101/pase',
        agendaMedica: agendaDePrueba(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        '/medico/turnos/10/consultas/101',
      );
      expect(find.byType(OtorgarPaseView), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
