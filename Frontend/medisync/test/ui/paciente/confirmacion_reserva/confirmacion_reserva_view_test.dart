// Widget tests de «¡Reserva Confirmada!» (CU 2.2 fase visual) — plan §10 M4:
// ticket con datos demo (nombres resueltos), nota de ventanilla con 15
// minutos (RN-06), apertura sin datos → aviso + botón volver sin crash,
// acciones que navegan y bloque del paciente oculto cuando no hay datos.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/componentes/banner_mensaje.dart';
import 'package:medisync/ui/paciente/confirmacion_reserva/confirmacion_reserva_view.dart';
import 'package:medisync/ui/paciente/reservar_orden/reservar_orden_view_model.dart';

final _reservaDemo = Reserva(
  id: 74924,
  turnoId: 1,
  fecha: DateTime(2026, 11, 11),
  numeroEnTurno: 3,
  estado: EstadoReserva.RESERVADO,
  medicoId: 1,
  especialidadId: 1,
  pacienteId: 1,
);

DatosConfirmacionReserva _paquete({
  DatosPacienteReserva? paciente,
}) =>
    DatosConfirmacionReserva(
      reserva: _reservaDemo,
      horaInicioTurno: '10:15',
      nombreEspecialidad: 'Terapia',
      nombreMedico: 'Dr. Orlando Fernández',
      nombreConsultorio: 'Consultorio 3',
      datosPaciente: paciente,
    );

/// Router mínimo: el ticket hospeda en su ruta real y las dos rutas destino
/// de las acciones quedan capturadas en [registro].
class _Harness extends StatelessWidget {
  const _Harness({required this.datos, required this.registro});

  final DatosConfirmacionReserva? datos;
  final Map<String, Object?> registro;

  @override
  Widget build(BuildContext context) {
    final router = GoRouter(
      initialLocation: RutaApp.pacienteReservaConfirmada.path,
      routes: [
        GoRoute(
          path: RutaApp.pacienteReservaConfirmada.path,
          name: RutaApp.pacienteReservaConfirmada.name,
          builder: (context, state) => ConfirmacionReservaView(
            datos: state.extra is DatosConfirmacionReserva
                ? state.extra! as DatosConfirmacionReserva
                : datos,
          ),
        ),
        GoRoute(
          path: RutaApp.pacienteReservarOrden.path,
          name: RutaApp.pacienteReservarOrden.name,
          builder: (context, state) =>
              const Text('Destino: formulario de reserva'),
        ),
        GoRoute(
          path: RutaApp.paciente.path,
          name: RutaApp.paciente.name,
          builder: (context, state) => const Text('Destino: inicio'),
        ),
      ],
    );
    return MaterialApp.router(routerConfig: router);
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required DatosConfirmacionReserva? datos,
  required Map<String, Object?> registro,
  Size tamano = const Size(800, 1200),
}) async {
  await tester.binding.setSurfaceSize(tamano);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(_Harness(datos: datos, registro: registro));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('El ticket muestra los bloques del mock con los datos demo', (
    tester,
  ) async {
    await _pump(
      tester,
      datos: _paquete(
        paciente: const DatosPacienteReserva(
          nombre: 'Romina Oliveira',
          cedula: '4.821.934-2',
          correo: 'paciente@medisync.com',
        ),
      ),
      registro: {},
    );

    expect(find.text('¡Reserva confirmada!'), findsOneWidget);
    expect(
      find.text('Tu consulta médica fue agendada correctamente.'),
      findsOneWidget,
    );
    expect(find.text('Código: 74924'), findsOneWidget);
    // Bloque del paciente.
    expect(find.text('Datos del paciente'), findsOneWidget);
    expect(find.text('Nombre completo'), findsOneWidget);
    expect(find.text('Romina Oliveira'), findsOneWidget);
    expect(find.text('Cédula de identidad'), findsOneWidget);
    expect(find.text('4.821.934-2'), findsOneWidget);
    expect(find.text('Correo de contacto'), findsOneWidget);
    expect(find.text('paciente@medisync.com'), findsOneWidget);
    // Bloque de la reserva.
    expect(find.text('Detalles de la reserva'), findsOneWidget);
    expect(find.text('Especialidad'), findsOneWidget);
    expect(find.text('Terapia'), findsOneWidget);
    expect(find.text('Médico'), findsOneWidget);
    expect(find.text('Dr. Orlando Fernández'), findsOneWidget);
    expect(find.text('Día y hora'), findsOneWidget);
    expect(find.text('Miércoles 11 de noviembre de 2026, 10:15'), findsOneWidget);
    expect(find.text('Estado'), findsOneWidget);
    expect(find.text('Confirmada'), findsOneWidget);
    expect(find.text('Consultorio'), findsOneWidget);
    expect(find.text('Consultorio 3'), findsOneWidget);
    expect(find.text('Número de atención'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Nueva reserva'), findsOneWidget);
    expect(find.text('Ir al inicio'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('La nota de ventanilla dice 15 minutos (RN-06, no los 30 del mock)', (
    tester,
  ) async {
    await _pump(tester, datos: _paquete(), registro: {});
    expect(
      find.textContaining('al menos 15 minutos antes de la consulta'),
      findsOneWidget,
    );
    expect(find.textContaining('30 minutos'), findsNothing);
  });

  testWidgets('Sin datos: aviso y botón volver, sin crash', (tester) async {
    await _pump(tester, datos: null, registro: {});
    expect(find.byType(BannerMensaje), findsOneWidget);
    expect(
      find.text('No hay datos de la reserva para mostrar.'),
      findsOneWidget,
    );
    expect(find.text('Volver'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sin datos del paciente: el bloque no se muestra (sin inventar)', (
    tester,
  ) async {
    await _pump(tester, datos: _paquete(), registro: {});
    expect(find.text('Datos del paciente'), findsNothing);
    expect(find.text('Nombre completo'), findsNothing);
    // El resto del ticket sigue completo.
    expect(find.text('¡Reserva confirmada!'), findsOneWidget);
    expect(find.text('Consultorio 3'), findsOneWidget);
  });

  testWidgets('«Nueva Reserva» vuelve al formulario; «Ir al Inicio» al inicio', (
    tester,
  ) async {
    final registro = <String, Object?>{};
    final router = GoRouter(
      initialLocation: RutaApp.pacienteReservaConfirmada.path,
      routes: [
        GoRoute(
          path: RutaApp.pacienteReservaConfirmada.path,
          name: RutaApp.pacienteReservaConfirmada.name,
          builder: (context, state) =>
              ConfirmacionReservaView(datos: _paquete()),
        ),
        GoRoute(
          path: RutaApp.pacienteReservarOrden.path,
          name: RutaApp.pacienteReservarOrden.name,
          builder: (context, state) {
            registro['formulario'] =
                GoRouter.of(context).routeInformationProvider.value.uri.path;
            return const Text('Destino: formulario de reserva');
          },
        ),
        GoRoute(
          path: RutaApp.paciente.path,
          name: RutaApp.paciente.name,
          builder: (context, state) {
            registro['inicio'] =
                GoRouter.of(context).routeInformationProvider.value.uri.path;
            return const Text('Destino: inicio');
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nueva reserva'));
    await tester.pumpAndSettle();
    expect(registro['formulario'], '/paciente/reservar-orden');
    expect(find.text('Destino: formulario de reserva'), findsOneWidget);
  });

  testWidgets('«Ir al Inicio» navega a /paciente', (tester) async {
    final registro = <String, Object?>{};
    final router = GoRouter(
      initialLocation: RutaApp.pacienteReservaConfirmada.path,
      routes: [
        GoRoute(
          path: RutaApp.pacienteReservaConfirmada.path,
          name: RutaApp.pacienteReservaConfirmada.name,
          builder: (context, state) =>
              ConfirmacionReservaView(datos: _paquete()),
        ),
        GoRoute(
          path: RutaApp.paciente.path,
          name: RutaApp.paciente.name,
          builder: (context, state) {
            registro['inicio'] =
                GoRouter.of(context).routeInformationProvider.value.uri.path;
            return const Text('Destino: inicio');
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ir al inicio'));
    await tester.pumpAndSettle();
    expect(registro['inicio'], '/paciente');
  });

  testWidgets('320px: el ticket renderiza sin overflows', (tester) async {
    await _pump(
      tester,
      datos: _paquete(
        paciente: const DatosPacienteReserva(
          nombre: 'Romina Oliveira',
          cedula: '4.821.934-2',
          correo: 'paciente@medisync.com',
        ),
      ),
      registro: {},
      tamano: const Size(320, 1400),
    );
    expect(tester.takeException(), isNull);
  });
}
