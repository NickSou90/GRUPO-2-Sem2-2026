import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/agenda_medica_repo.dart';
import 'package:medisync/data/repositories/consulta_repo.dart';
import 'package:medisync/data/repositories/historia_clinica_medico_repo.dart';
import 'package:medisync/domain/models/consulta_clinica.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/medico/historia_clinica/historia_clinica_paciente_view.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/agenda.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/pase_consulta.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/componentes/seccion_pases.dart';
import 'package:medisync/ui/medico/crear_consulta/crear_consulta_view.dart';
import 'package:medisync/ui/medico/otorgar_pase/otorgar_pase_view.dart';
import 'package:medisync/ui/medico/registrar_consulta_medica/registrar_consulta_medica_view.dart';
import 'package:medisync/ui/medico/turnos/agenda_medica.dart';

/// Reservas emitidas sin consulta que devuelve «Crear Consulta». Son de hoy:
/// la consulta todavía admite pases (hasta 7 días después).
List<ReservaOrden> emitidasDePrueba({DateTime? fecha}) => [
  ReservaOrden(
    id: 101,
    pacienteId: 7,
    turnoId: 10,
    fecha: fecha ?? DateUtils.dateOnly(DateTime.now()),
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
    pacienteId: 8,
    turnoId: 10,
    fecha: fecha ?? DateUtils.dateOnly(DateTime.now()),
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

/// Historia clínica falsa: una consulta por paciente, con su detalle.
class HistoriaFalsa implements HistoriaClinicaMedicoRepository {
  final pedidos = <int>[];

  @override
  Future<List<ConsultaClinica>> consultasDelPaciente(int pacienteId) async {
    pedidos.add(pacienteId);
    return [
      ConsultaClinica(
        id: '900',
        pacienteId: '$pacienteId',
        medico: 'Otra Médica',
        especialidad: 'Neurología',
        fecha: DateTime(2026, 9, 1),
        diagnostico: 'Migraña crónica',
        traeHora: false,
      ),
    ];
  }

  @override
  Future<ConsultaClinica> detalle(String consultaId) async => ConsultaClinica(
    id: consultaId,
    pacienteId: '7',
    medico: 'Otra Médica',
    especialidad: 'Neurología',
    fecha: DateTime(2026, 9, 1),
    motivo: 'Dolor de cabeza frecuente',
    diagnostico: 'Migraña crónica',
    tratamiento: 'Analgésicos',
    instrucciones: 'Control en un mes',
    traeHora: false,
  );
}

AgendaMedica agendaDePrueba({
  ApiClient? api,
  ReservasParaConsultaRepository? paraConsulta,
  HistoriaClinicaMedicoRepository? historia,
}) => AgendaMedica(
  repositorioHistoria: historia ?? HistoriaFalsa(),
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
      pacienteId: 7,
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
/// elige la especialidad y 1 mes de vigencia (botón +) y lo suma a la lista.
Future<void> agregarPase(WidgetTester tester, int especialidadId) async {
  await pulsar(tester, find.byKey(const Key('agregar-pase')));
  await pulsar(
    tester,
    find.byKey(ValueKey('pase-especialidad-$especialidadId')),
  );
  await pulsar(tester, find.byKey(const Key('pase-meses-mas')));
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
        expect(find.text(SeccionPases.textoSinVigencia), findsOneWidget);
        // Fuera de 1 a 12 no se agrega.
        await tester.enterText(find.byKey(const Key('pase-meses')), '15');
        await pulsar(tester, find.byKey(const Key('pase-agregar')));
        expect(
          find.text(SeccionPases.textoVigenciaFueraDeRango),
          findsOneWidget,
        );
        expect(find.byKey(const Key('pase-vence-el')), findsNothing);
        // El número se escribe y se ajusta con +/–; no baja de 1 ni pasa de 12.
        await tester.enterText(find.byKey(const Key('pase-meses')), '12');
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<IconButton>(find.byKey(const Key('pase-meses-mas')))
              .onPressed,
          isNull,
        );
        await pulsar(tester, find.byKey(const Key('pase-meses-menos')));
        expect(
          find.text(
            'Vence el ${DateUtilsAgenda.fechaCorta(vencimientoPorMeses(DateTime.now(), 11))}',
          ),
          findsOneWidget,
        );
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
          [for (final pase in cuerpo['pases'] as List) pase['mesesVigencia']],
          [1, 11],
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

  testWidgets('Una reserva de hace más de 7 días no admite pases', (
    tester,
  ) async {
    final hace8 = DateUtils.dateOnly(DateTime.now())
        .subtract(const Duration(days: 8));
    final agenda = agendaDePrueba()
      ..paraConsulta = emitidasDePrueba(fecha: hace8);
    final router = crearAppRouter(
      ubicacionInicial: '/medico/crear-consulta/101',
      agendaMedica: agenda,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RegistrarConsultaMedicaView), findsOneWidget);
    expect(find.byKey(const Key('agregar-pase')), findsNothing);
    expect(find.textContaining('Pasaron más de 7 días'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final ancho in [320.0, 1280.0]) {
    testWidgets(
      'La historia clínica se abre desde Crear Consulta y vuelve a donde estaba en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final historia = HistoriaFalsa();
        final agenda = agendaDePrueba(historia: historia);
        final router = crearAppRouter(
          ubicacionInicial: RutaApp.medicoCrearConsulta.path,
          agendaMedica: agenda,
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
        );
        await tester.pumpAndSettle();

        // Desde la lista de «Crear Consulta».
        await pulsar(
          tester,
          find.byKey(const ValueKey('historia-paciente-101')),
        );
        expect(
          router.routeInformationProvider.value.uri.path,
          '/medico/historia-clinica/7',
        );
        expect(find.byType(HistoriaClinicaPacienteView), findsOneWidget);
        expect(find.text('Paciente de prueba A'), findsOneWidget);
        expect(historia.pedidos, [7]);
        expect(
          tester.widget<NavbarMedico>(find.byType(NavbarMedico)).seccionActual,
          SeccionMedico.crearConsulta,
        );
        // Incluye consultas con otros médicos; al desplegar trae el detalle.
        expect(find.textContaining('Otra Médica'), findsOneWidget);
        await pulsar(tester, find.textContaining('Neurología'));
        expect(find.text('Dolor de cabeza frecuente'), findsOneWidget);
        expect(find.text('Control en un mes'), findsOneWidget);

        await pulsar(tester, find.text('Volver'));
        expect(
          router.routeInformationProvider.value.uri.path,
          RutaApp.medicoCrearConsulta.path,
        );

        // Desde el formulario: al volver el borrador sigue ahí.
        await pulsar(tester, find.text('Paciente de prueba A'));
        final motivo = find.byType(TextFormField).first;
        await tester.ensureVisible(motivo);
        await tester.enterText(motivo, 'Borrador sin guardar');
        await pulsar(tester, find.byKey(const Key('contexto-ver-historia')));
        expect(find.byType(HistoriaClinicaPacienteView), findsOneWidget);
        await pulsar(tester, find.text('Volver'));
        expect(
          router.routeInformationProvider.value.uri.path,
          '/medico/crear-consulta/101',
        );
        expect(find.text('Borrador sin guardar'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('La historia clínica se abre desde Mis turnos', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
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

    await pulsar(tester, find.widgetWithText(ListTile, 'Lunes 26/10/2026'));
    await pulsar(tester, find.byKey(const ValueKey('historia-paciente-101')));
    expect(
      router.routeInformationProvider.value.uri.path,
      '/medico/historia-clinica/7',
    );
    expect(
      tester.widget<NavbarMedico>(find.byType(NavbarMedico)).seccionActual,
      SeccionMedico.turnos,
    );
    expect(
      find.text(
        'Cédula: 12345678 · Todas las consultas del paciente, '
        'también las de otros médicos.',
      ),
      findsOneWidget,
    );
    await pulsar(tester, find.text('Volver'));
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.medicoTurnos.path,
    );
    expect(tester.takeException(), isNull);
  });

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
