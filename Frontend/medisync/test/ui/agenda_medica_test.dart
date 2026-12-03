import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/models/agenda.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/turnos/agenda_medica.dart';
import 'package:medisync/ui/medico/turnos/listado_turnos_view.dart';

const turnos = [
  TurnoSemanal(
    id: 10,
    medicoId: 1,
    diaSemana: 'LUNES',
    horaInicio: '09:00',
    horaFin: '12:00',
    estado: EstadoTurno.habilitado,
    especialidad: 'Especialidad con una denominación extensa',
    consultorio: 'Consultorio con una denominación extensa',
  ),
  TurnoSemanal(
    id: 11,
    medicoId: 1,
    diaSemana: 'LUNES',
    horaInicio: '14:00',
    horaFin: '16:00',
    estado: EstadoTurno.habilitado,
  ),
  TurnoSemanal(
    id: 12,
    medicoId: 1,
    diaSemana: 'MIÉRCOLES',
    horaInicio: '10:00',
    horaFin: '12:00',
    estado: EstadoTurno.habilitado,
  ),
  TurnoSemanal(
    id: 13,
    medicoId: 1,
    diaSemana: 'VIERNES',
    horaInicio: '10:00',
    horaFin: '12:00',
    estado: EstadoTurno.habilitado,
  ),
  TurnoSemanal(
    id: 20,
    medicoId: 2,
    diaSemana: 'MARTES',
    horaInicio: '17:00',
    horaFin: '18:00',
    estado: EstadoTurno.habilitado,
  ),
  TurnoSemanal(
    id: 30,
    medicoId: 1,
    diaSemana: 'JUEVES',
    horaInicio: '18:00',
    horaFin: '19:00',
    estado: EstadoTurno.suspendidoTemporal,
  ),
];

List<ReservaOrden> reservas() => [
  ReservaOrden(
    id: 102,
    turnoId: 11,
    fecha: DateTime(2026, 10, 26),
    numero: 1,
    hora: '14:00',
    paciente: 'Paciente de la tarde',
  ),
  ReservaOrden(
    id: 104,
    turnoId: 10,
    fecha: DateTime(2026, 10, 26),
    numero: 1,
    hora: '10:00',
    paciente: 'Paciente segundo',
  ),
  ReservaOrden(
    id: 101,
    turnoId: 10,
    fecha: DateTime(2026, 10, 26, 9),
    numero: 2,
    hora: '09:00',
    paciente: 'Paciente con nombre extenso para verificar el ajuste del texto',
  ),
  ReservaOrden(
    id: 103,
    turnoId: 10,
    fecha: DateTime(2026, 11, 2),
    numero: 3,
    hora: '08:00',
    paciente: 'Paciente de otra semana',
  ),
  ReservaOrden(
    turnoId: 12,
    fecha: DateTime(2026, 10, 28),
    numero: 1,
    paciente: 'Reserva sin identificador',
  ),
  ReservaOrden(
    id: 201,
    turnoId: 20,
    fecha: DateTime(2026, 10, 26),
    numero: 1,
    paciente: 'Paciente de otro médico',
  ),
  ReservaOrden(
    id: 301,
    turnoId: 30,
    fecha: DateTime(2026, 10, 26),
    numero: 1,
    paciente: 'Paciente de turno suspendido',
  ),
];

Future<void> pulsar(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder dia(String etiqueta) => find.widgetWithText(ListTile, etiqueta);

void main() {
  for (final ancho in [320.0, 420.0, 768.0, 1280.0]) {
    testWidgets(
      'Agenda semanal: turnos de la semana y reservas del día agrupadas por '
      'turno, filtradas por día y médico, en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final seleccion = SeleccionAgendaMedica(fecha: DateTime(2026, 10, 26));
        addTearDown(seleccion.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.claro,
            home: Scaffold(
              body: ListadoTurnosView(
                medicoId: 1,
                turnos: turnos,
                reservas: reservas(),
                seleccion: seleccion,
              ),
            ),
          ),
        );

        expect(
          find.text('Semana del 25/10/2026 al 31/10/2026'),
          findsOneWidget,
        );
        expect(
          find.text('Selecciona un día para ver quién reservó en cada turno.'),
          findsOneWidget,
        );
        expect(find.byType(ListTile), findsNWidgets(3));
        expect(dia('Lunes 26/10/2026'), findsOneWidget);
        expect(dia('Miércoles 28/10/2026'), findsOneWidget);
        expect(dia('Viernes 30/10/2026'), findsOneWidget);
        expect(dia('Martes 27/10/2026'), findsNothing);
        expect(dia('Jueves 29/10/2026'), findsNothing);
        final izquierda = tester.getTopLeft(find.text('Turnos de la semana'));
        final derecha = tester.getTopLeft(find.text('Reservas de ese día'));
        if (ancho == 1280) {
          expect(derecha.dy, izquierda.dy);
          expect(derecha.dx, greaterThan(izquierda.dx));
        } else {
          expect(derecha.dy, greaterThan(izquierda.dy));
        }

        await pulsar(tester, dia('Lunes 26/10/2026'));
        expect(find.text('3 reservas para este día'), findsOneWidget);
        // Agrupadas por turno: encabezado de cada franja del día.
        expect(
          find.text(
            'Turno 09:00–12:00 · Especialidad con una denominación extensa'
            ' · Consultorio con una denominación extensa',
          ),
          findsOneWidget,
        );
        expect(find.text('Turno 14:00–16:00'), findsOneWidget);
        // Cada reserva queda dentro del grupo de su turno.
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('grupo-turno-11')),
            matching: find.text('Paciente de la tarde'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('grupo-turno-10')),
            matching: find.text('Paciente segundo'),
          ),
          findsOneWidget,
        );
        expect(find.text('Paciente de otra semana'), findsNothing);
        expect(find.text('Paciente de otro médico'), findsNothing);
        expect(find.text('Paciente de turno suspendido'), findsNothing);
        final primera = find.text(
          'Paciente con nombre extenso para verificar el ajuste del texto',
        );
        final segunda = find.text('Paciente segundo');
        final tarde = find.text('Paciente de la tarde');
        expect(
          tester.getTopLeft(primera).dy,
          lessThan(tester.getTopLeft(segunda).dy),
        );
        expect(
          tester.getTopLeft(segunda).dy,
          lessThan(tester.getTopLeft(tarde).dy),
        );
        expect(find.textContaining('09:00 · Número 2'), findsOneWidget);
        expect(find.textContaining('14:00 · Número 1'), findsOneWidget);
        // Solo muestra quién reservó: las filas no abren la consulta.
        final fila = tester.widget<ListTile>(
          find.byKey(const ValueKey('reserva-dia-102')),
        );
        expect(fila.onTap, isNull);
        expect(fila.trailing, isNull, reason: 'sin flecha de navegación');

        await pulsar(tester, dia('Miércoles 28/10/2026'));
        expect(find.text('Paciente de la tarde'), findsNothing);
        expect(find.textContaining('Horario no informado'), findsOneWidget);
        expect(find.text('Reserva sin identificador'), findsOneWidget);
        await pulsar(tester, dia('Viernes 30/10/2026'));
        expect(find.text('0 reservas para este día'), findsOneWidget);
        expect(find.text('Nadie reservó en este turno.'), findsOneWidget);

        await pulsar(tester, find.byTooltip('Semana siguiente'));
        expect(seleccion.inicioSemana, DateTime(2026, 11, 1));
        expect(seleccion.diaSeleccionado, isNull);
        expect(find.text('Semana del 1/11/2026 al 7/11/2026'), findsOneWidget);
        await pulsar(tester, dia('Lunes 2/11/2026'));
        expect(find.text('Paciente de otra semana'), findsOneWidget);
        expect(find.text('Paciente segundo'), findsNothing);
        await pulsar(tester, find.byTooltip('Semana anterior'));
        expect(seleccion.inicioSemana, DateTime(2026, 10, 25));
        expect(seleccion.diaSeleccionado, isNull);
        await pulsar(tester, find.text('Esta semana'));
        expect(
          seleccion.inicioSemana,
          DateUtilsAgenda.inicioSemana(DateTime.now()),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('El calendario elige una semana y cancelar conserva el día', (
    tester,
  ) async {
    final seleccion = SeleccionAgendaMedica(fecha: DateTime(2026, 10, 26));
    addTearDown(seleccion.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: ListadoTurnosView(
            medicoId: 1,
            turnos: turnos,
            seleccion: seleccion,
          ),
        ),
      ),
    );
    await pulsar(tester, dia('Lunes 26/10/2026'));
    await pulsar(tester, find.byTooltip('Elegir semana'));
    await pulsar(tester, find.text('Cancelar'));
    expect(seleccion.diaSeleccionado, DateTime(2026, 10, 26));
    await pulsar(tester, find.byTooltip('Elegir semana'));
    await pulsar(tester, find.text('18'));
    await pulsar(tester, find.text('Aceptar'));
    expect(seleccion.inicioSemana, DateTime(2026, 10, 18));
    expect(seleccion.diaSeleccionado, isNull);
    expect(dia('Lunes 19/10/2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('La semana y sus días atraviesan el cambio de año', (
    tester,
  ) async {
    final seleccion = SeleccionAgendaMedica(fecha: DateTime(2027, 1, 1));
    addTearDown(seleccion.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: ListadoTurnosView(
            medicoId: 1,
            turnos: turnos,
            seleccion: seleccion,
          ),
        ),
      ),
    );
    expect(find.text('Semana del 27/12/2026 al 2/1/2027'), findsOneWidget);
    expect(dia('Lunes 28/12/2026'), findsOneWidget);
    expect(dia('Viernes 1/1/2027'), findsOneWidget);
    await pulsar(tester, find.byTooltip('Semana siguiente'));
    expect(find.text('Semana del 3/1/2027 al 9/1/2027'), findsOneWidget);
    expect(dia('Lunes 4/1/2027'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
