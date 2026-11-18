import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/agenda_medica_repo.dart';
import 'package:medisync/data/repositories/consulta_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/agenda.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/crear_consulta/crear_consulta_view.dart';
import 'package:medisync/ui/medico/otorgar_pase/otorgar_pase_view.dart';
import 'package:medisync/ui/medico/registrar_consulta_medica/registrar_consulta_medica_view.dart';
import 'package:medisync/ui/medico/turnos/agenda_medica.dart';

/// Reservas emitidas sin consulta que devuelve «Crear Consulta».
List<ReservaOrden> emitidasDePrueba() => [
  ReservaOrden(
    id: 101,
    turnoId: 10,
    fecha: DateTime(2026, 10, 26),
    numero: 1,
    hora: '09:00',
    paciente: 'Paciente de prueba A',
    cedulaPaciente: '12345678',
    especialidad: 'Clínica médica',
    especialidadId: 3,
    consultorio: 'Consultorio 3',
    estado: 'EMITIDO',
  ),
  ReservaOrden(
    id: 102,
    turnoId: 10,
    fecha: DateTime(2026, 10, 26),
    numero: 2,
    hora: '09:15',
    paciente: 'Paciente de prueba B',
    cedulaPaciente: '87654321',
    estado: 'EMITIDO',
  ),
];

class _ParaConsultaFake implements ReservasParaConsultaRepository {
  int lecturas = 0;

  @override
  Future<List<ReservaOrden>> listar() async {
    lecturas++;
    return emitidasDePrueba();
  }
}

AgendaMedica agendaDePrueba({
  ApiClient? api,
  ReservasParaConsultaRepository? paraConsulta,
}) => AgendaMedica(
  repositorioConsultas: api == null ? null : ConsultaRepositoryHttp(api),
  repositorioParaConsulta: paraConsulta ?? _ParaConsultaFake(),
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
      nombre: 'Clínica médica',
      descripcion: '',
      requierePase: true,
    ),
    Especialidad(
      id: 4,
      nombre: 'Neurología',
      descripcion: '',
      requierePase: true,
    ),
    Especialidad(
      id: 5,
      nombre: 'Medicina general',
      descripcion: '',
      requierePase: false,
    ),
  ],
);

/// Agrega un pase desde la sección del formulario: abre «Agregar pase»,
/// elige la especialidad y el vencimiento (hoy) y lo suma a la lista.
Future<void> agregarPase(WidgetTester tester, int especialidadId) async {
  await pulsar(tester, find.byKey(const Key('agregar-pase')));
  await pulsar(
    tester,
    find.byKey(ValueKey('pase-especialidad-$especialidadId')),
  );
  await pulsar(tester, find.byKey(const Key('pase-vencimiento')));
  await pulsar(tester, find.text('OK'));
  await pulsar(tester, find.byKey(const Key('pase-agregar')));
}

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
    testWidgets(
      'Crear Consulta → consulta con pases al final del formulario en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final solicitudes = <http.Request>[];
        final cliente = MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer token-prueba');
          expect(request.url.path, '/api/consultas');
          solicitudes.add(request);
          return http.Response(
            jsonEncode({
              'id': 42,
              'pacienteId': 1,
              'medicoId': 1,
              'especialidadId': 3,
              'fecha': '2026-10-26',
              ...jsonDecode(request.body) as Map<String, dynamic>,
            }),
            201,
          );
        });
        addTearDown(cliente.close);
        final agenda = agendaDePrueba(
          api: ApiClient(
            tokenProvider: const TokenProviderFijo('token-prueba'),
            cliente: cliente,
          ),
        );
        addTearDown(agenda.seleccion.dispose);
        final router = crearAppRouter(
          ubicacionInicial: RutaApp.medicoCrearConsulta.path,
          agendaMedica: agenda,
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
        );
        await tester.pumpAndSettle();

        expect(find.byType(CrearConsultaView), findsOneWidget);
        expect(find.text('2 reservas pendientes'), findsOneWidget);
        await pulsar(tester, find.text('Paciente de prueba A'));
        expect(
          router.routeInformationProvider.value.uri.path,
          '/medico/crear-consulta/101',
        );
        expect(find.byType(RegistrarConsultaMedicaView), findsOneWidget);
        expect(find.text('Cédula: 12345678'), findsOneWidget);
        // Ya no hay enlace a «Otorgar pase»: los pases van en el formulario.
        expect(
          find.widgetWithText(OutlinedButton, 'Otorgar pase'),
          findsNothing,
        );

        // La validación impide registrar con datos incompletos.
        await pulsar(
          tester,
          find.widgetWithText(FilledButton, 'Confirmar y registrar consulta'),
        );
        expect(agenda.borrador(101).consultaRegistrada, isNull);
        expect(solicitudes, isEmpty);
        for (var i = 0; i < 4; i++) {
          final campo = find.byType(TextFormField).at(i);
          await tester.ensureVisible(campo);
          await tester.enterText(campo, 'Dato clínico $i');
        }

        // «Agregar pase» lista solo las especialidades que requieren pase;
        // la de la consulta queda como renovación.
        await pulsar(tester, find.byKey(const Key('agregar-pase')));
        expect(find.byKey(const ValueKey('pase-especialidad-5')), findsNothing);
        await pulsar(tester, find.byKey(const ValueKey('pase-especialidad-3')));
        expect(
          find.text('Clínica médica · Renovación de especialidad'),
          findsOneWidget,
        );
        await pulsar(tester, find.byKey(const Key('pase-cancelar')));
        expect(find.byKey(const ValueKey('pase-pendiente-3')), findsNothing);

        await agregarPase(tester, 3);
        expect(find.byKey(const ValueKey('pase-pendiente-3')), findsOneWidget);
        // Debajo vuelve a estar la opción para seguir agregando.
        expect(find.byKey(const Key('agregar-pase')), findsOneWidget);

        // Otra especialidad es una derivación; la ya agregada no se repite.
        await pulsar(tester, find.byKey(const Key('agregar-pase')));
        expect(find.byKey(const ValueKey('pase-especialidad-3')), findsNothing);
        await pulsar(tester, find.byKey(const ValueKey('pase-especialidad-4')));
        expect(
          find.text('Neurología · Derivación a otra especialidad'),
          findsOneWidget,
        );
        await pulsar(tester, find.byKey(const Key('pase-agregar')));
        expect(
          find.text('Seleccione el vencimiento del pase.'),
          findsOneWidget,
        );
        await pulsar(tester, find.byKey(const Key('pase-vencimiento')));
        await pulsar(tester, find.text('OK'));
        await pulsar(tester, find.byKey(const Key('pase-agregar')));
        expect(find.byKey(const ValueKey('pase-pendiente-4')), findsOneWidget);
        expect(agenda.borrador(101).pases, hasLength(2));
        expect(solicitudes, isEmpty);

        await pulsar(
          tester,
          find.widgetWithText(FilledButton, 'Confirmar y registrar consulta'),
        );
        expect(agenda.borrador(101).consultaRegistrada?.id, 42);
        // Una sola llamada: la consulta con sus pases.
        expect(solicitudes, hasLength(1));
        final cuerpo = jsonDecode(solicitudes.single.body) as Map;
        expect(cuerpo['idReserva'], 101);
        expect(
          [for (final pase in cuerpo['pases'] as List) pase['especialidadId']],
          [3, 4],
        );
        expect(
          (cuerpo['pases'] as List).first['fechaVencimiento'],
          matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')),
        );
        expect(
          find.text('Consulta médica #42 registrada con éxito con 2 pases.'),
          findsOneWidget,
        );
        expect(find.text('Consulta registrada'), findsOneWidget);
        // Confirmada: los pases quedan otorgados y no se agregan más.
        expect(find.byKey(const Key('agregar-pase')), findsNothing);
        expect(find.textContaining('· Otorgado'), findsNWidgets(2));

        await pulsar(tester, find.text('Volver a Crear Consulta'));
        expect(
          router.routeInformationProvider.value.uri.path,
          RutaApp.medicoCrearConsulta.path,
        );
        await pulsar(tester, find.text('Paciente de prueba B'));
        expect(find.text('Cédula: 87654321'), findsOneWidget);
        expect(find.text('Dato clínico 0'), findsNothing);
        expect(find.byKey(const ValueKey('pase-pendiente-3')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  // Rutas anteriores: la consulta ya no se abre desde «Mis turnos».
  for (final path in [
    '/medico/registrar-consulta',
    '/medico/turnos/20/consultas',
    '/medico/turnos/invalido/consultas',
  ]) {
    testWidgets('Una ruta anterior vuelve a Mis turnos: $path', (tester) async {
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
      expect(find.byType(RegistrarConsultaMedicaView), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Quitar un pase lo saca de la lista antes de confirmar', (
    tester,
  ) async {
    final agenda = agendaDePrueba()..paraConsulta = emitidasDePrueba();
    final router = crearAppRouter(
      ubicacionInicial: '/medico/crear-consulta/101',
      agendaMedica: agenda,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    await agregarPase(tester, 4);
    expect(agenda.borrador(101).pases, hasLength(1));
    await pulsar(tester, find.byTooltip('Quitar pase'));
    expect(agenda.borrador(101).pases, isEmpty);
    expect(find.byKey(const ValueKey('pase-pendiente-4')), findsNothing);

    // «Limpiar» también vacía los pases agregados.
    await agregarPase(tester, 4);
    await pulsar(tester, find.widgetWithText(OutlinedButton, 'Limpiar'));
    expect(agenda.borrador(101).pases, isEmpty);
    expect(tester.takeException(), isNull);
  });

  for (final path in [
    '/medico/crear-consulta/999',
    '/medico/crear-consulta/invalido',
    '/medico/crear-consulta/999/pase',
  ]) {
    testWidgets(
      'Una reserva que no está en «Crear Consulta» vuelve a la lista: $path',
      (tester) async {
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
          RutaApp.medicoCrearConsulta.path,
        );
        expect(find.byType(CrearConsultaView), findsOneWidget);
        expect(find.byType(RegistrarConsultaMedicaView), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'La URL anterior del pase abre el formulario, que ya tiene los pases',
    (tester) async {
      final agenda = agendaDePrueba()..paraConsulta = emitidasDePrueba();
      final router = crearAppRouter(
        ubicacionInicial: '/medico/crear-consulta/101/pase',
        agendaMedica: agenda,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        '/medico/crear-consulta/101',
      );
      expect(find.byType(RegistrarConsultaMedicaView), findsOneWidget);
      expect(find.byType(OtorgarPaseView), findsNothing);
      expect(find.byKey(const Key('agregar-pase')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '«Crear Consulta» está en la barra y en el inicio, y queda marcada',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1680, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.medico.path,
        agendaMedica: agendaDePrueba(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('acceso-medico-crearConsulta')),
        findsOneWidget,
      );
      await pulsar(tester, find.widgetWithText(TextButton, 'Crear Consulta'));
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.medicoCrearConsulta.path,
      );
      expect(find.byType(CrearConsultaView), findsOneWidget);
      final marcada = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.selected == true &&
            w.child is Text &&
            (w.child! as Text).data == 'Crear Consulta',
      );
      expect(marcada, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
