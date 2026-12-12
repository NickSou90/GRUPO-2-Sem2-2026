import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/especialidad_repo.dart';
import 'package:medisync/data/repositories/turno_repo.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/preview_suspension.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/domain/models/agenda.dart' as lectura;
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/ui/medico/turnos/agenda_medica.dart';
import 'package:medisync/data/repositories/agenda_medica_repo.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/turnos/listado_turnos_view.dart';
import 'package:medisync/ui/medico/turnos/consultas_dia_view.dart';

class _TurnoRepoFake implements TurnoRepo {
  final llamadasFiltro = <({int? minimoReservas, int? maximoReservas})>[];

  final turnos = [
    Turno.fromJson(const {
      'id': 51,
      'diaSemana': 'LUNES',
      'horaInicio': '09:00:00',
      'horaFin': '12:00:00',
      'medicoId': 17,
      'especialidadId': 4,
      'consultorioId': 2,
      'capacidadMaxima': 6,
      'estado': 'HABILITADO',
      'cantidadReservas': 3,
    }),
    Turno.fromJson(const {
      'id': 52,
      'diaSemana': 'MARTES',
      'horaInicio': '14:00:00',
      'horaFin': '16:00:00',
      'medicoId': 17,
      'especialidadId': 5,
      'consultorioId': 3,
      'capacidadMaxima': 4,
      'estado': 'SUSPENDIDO_TEMPORAL',
      'cantidadReservas': 1,
    }),
  ];

  @override
  Future<List<Turno>> listarMisTurnos({
    int? minimoReservas,
    int? maximoReservas,
  }) async {
    llamadasFiltro.add((
      minimoReservas: minimoReservas,
      maximoReservas: maximoReservas,
    ));
    return turnos.where((turno) {
      final cantidad = turno.cantidadReservas ?? 0;
      return (minimoReservas == null || cantidad >= minimoReservas) &&
          (maximoReservas == null || cantidad <= maximoReservas);
    }).toList();
  }

  @override
  Future<List<Turno>> listarTurnosSuspendidosTemporales() async => const [];

  @override
  Future<List<Turno>> listarTurnosDeConsultorio(int consultorioId) async =>
      const [];

  @override
  Future<List<Turno>> listarTodosLosTurnos({EstadoTurno? estado}) async =>
      const [];

  @override
  Future<List<Turno>> listarTurnos({
    int? consultorioId,
    int? especialidadId,
    EstadoTurno? estado,
    int? page,
    int? size,
  }) async => const [];

  @override
  Future<DatosFormularioAlta> obtenerDatosFormularioAlta() =>
      throw UnimplementedError();

  @override
  Future<Turno> crearTurno({
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
    required int medicoId,
    required int especialidadId,
    required int consultorioId,
  }) => throw UnimplementedError();

  @override
  Future<PreviewSuspension> previsualizarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
  }) => throw UnimplementedError();

  @override
  Future<Turno> confirmarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
    required String fechaEnVigorConfirmada,
    required String huellaReservasConfirmadas,
  }) => throw UnimplementedError();

  @override
  Future<Turno> habilitarTurno({
    required int turnoId,
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
  }) => throw UnimplementedError();
}

class _EspecialidadRepoFake implements EspecialidadRepository {
  @override
  Future<List<Especialidad>> listar() async => const [
    Especialidad(
      id: 4,
      nombre: 'Cardiología',
      descripcion: 'Atención cardíaca',
      requierePase: true,
    ),
    Especialidad(
      id: 5,
      nombre: 'Neurología',
      descripcion: 'Atención neurológica',
      requierePase: false,
    ),
  ];

  @override
  Future<Especialidad> darAlta({
    required String nombre,
    required String descripcion,
    required bool requierePase,
  }) => throw UnimplementedError();

  @override
  Future<Especialidad> configurarPasePrevio({
    required int especialidadId,
    required bool requierePase,
  }) => throw UnimplementedError();
}

void main() {
  testWidgets('ordena los días por fecha o por cantidad de reservas', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final seleccion = SeleccionAgendaMedica(fecha: DateTime(2026, 11, 2));
    addTearDown(seleccion.dispose);
    lectura.TurnoSemanal turno(int id, String dia) => lectura.TurnoSemanal(
      id: id,
      medicoId: 17,
      diaSemana: dia,
      horaInicio: '09:00',
      horaFin: '12:00',
      estado: lectura.EstadoTurno.habilitado,
    );
    final reservas = [
      for (var i = 0; i < 2; i++)
        lectura.ReservaOrden(
          id: 200 + i,
          turnoId: 72,
          fecha: DateTime(2026, 11, 3),
          numero: i + 1,
          paciente: 'Paciente de prueba $i',
        ),
    ];
    Future<void> mostrar(OrdenDiasAgenda orden, bool ascendente) =>
        tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.claro,
            home: Scaffold(
              body: ListadoTurnosView(
                medicoId: 17,
                turnos: [turno(71, 'LUNES'), turno(72, 'MARTES')],
                reservas: reservas,
                seleccion: seleccion,
                ordenDias: orden,
                ordenAscendente: ascendente,
              ),
            ),
          ),
        );
    double alto(String dia) =>
        tester.getTopLeft(find.widgetWithText(ListTile, dia)).dy;

    await mostrar(OrdenDiasAgenda.fecha, true);
    await tester.pumpAndSettle();
    expect(alto('Lunes 2/11/2026'), lessThan(alto('Martes 3/11/2026')));

    await mostrar(OrdenDiasAgenda.reservas, false);
    await tester.pumpAndSettle();
    expect(alto('Martes 3/11/2026'), lessThan(alto('Lunes 2/11/2026')));

    await mostrar(OrdenDiasAgenda.fecha, false);
    await tester.pumpAndSettle();
    expect(alto('Martes 3/11/2026'), lessThan(alto('Lunes 2/11/2026')));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Máximo 3 excluye el miércoles con 4 consultas repartidas entre 3 turnos',
    (tester) async {
      final repo = _TurnoRepoFake();
      repo.turnos.clear();
      for (var i = 0; i < 3; i++) {
        repo.turnos.add(
          Turno.fromJson({
            'id': 51 + i,
            'diaSemana': 'MIERCOLES',
            'horaInicio': '09:00:00',
            'horaFin': '12:00:00',
            'medicoId': 17,
            'especialidadId': 4,
            'consultorioId': 2,
            'capacidadMaxima': 6,
            'estado': 'HABILITADO',
            'cantidadReservas': i == 0 ? 2 : 1,
          }),
        );
      }
      final agenda = AgendaMedica(
        seleccion: SeleccionAgendaMedica(fecha: DateTime(2026, 11, 4)),
        reservas: [
          for (var i = 0; i < 4; i++)
            lectura.ReservaOrden(
              id: 100 + i,
              turnoId: i < 2 ? 51 : 50 + i,
              fecha: DateTime(2026, 11, 4),
              numero: i + 1,
              paciente: 'Paciente de prueba $i',
            ),
        ],
      );
      addTearDown(agenda.seleccion.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: ListadoTurnosView(
              agenda: agenda,
              repositorio: repo,
              repositorioEspecialidades: _EspecialidadRepoFake(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final miercoles = find.widgetWithText(ListTile, 'Miércoles 4/11/2026');
      await tester.ensureVisible(miercoles);
      await tester.tap(miercoles);
      await tester.pumpAndSettle();
      expect(find.text('3 turnos · 4 reservas'), findsOneWidget);
      expect(find.text('4 reservas para este día'), findsOneWidget);
      final maximo = find.widgetWithText(TextField, 'Máximo de reservas');
      await tester.ensureVisible(maximo);
      await tester.enterText(maximo, '3');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Filtrar días'));
      await tester.tap(find.text('Filtrar días'));
      await tester.pumpAndSettle();
      expect(find.text('Máximo: 3 reservas/día'), findsOneWidget);
      expect(miercoles, findsNothing);
      expect(find.text('4 reservas para este día'), findsNothing);
      expect(
        find.text(
          'No hay días que cumplan el rango de reservas en esta semana.',
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(maximo);
      await tester.enterText(maximo, '4');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Filtrar días'));
      await tester.tap(find.text('Filtrar días'));
      await tester.pumpAndSettle();
      expect(miercoles, findsOneWidget);
      expect(find.text('3 turnos · 4 reservas'), findsOneWidget);
      expect(find.text('4 reservas para este día'), findsOneWidget);
      expect(repo.llamadasFiltro, [
        (minimoReservas: null, maximoReservas: null),
      ]);
      expect(tester.takeException(), isNull);
    },
  );
  for (final ancho in [320.0, 1280.0]) {
    testWidgets(
      'La agenda real usa pacientes del turno y cambia de semana en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final fechas = <String>[];
        final cliente = MockClient((request) async {
          expect(request.url.path, '/api/turnos/51/pacientes');
          expect(request.headers['Authorization'], 'Bearer token-test');
          final fecha = request.url.queryParameters['fecha']!;
          fechas.add(fecha);
          if (fechas.length == 1) {
            return http.Response(
              jsonEncode({'detail': 'Error al consultar pacientes.'}),
              500,
            );
          }
          if (fecha == '2026-11-02') return http.Response('[]', 200);
          return http.Response(
            jsonEncode([
              {
                'reservaId': 101,
                'numeroEnTurno': 1,
                'nombrePaciente': 'Paciente de la agenda real',
                'cedulaPaciente': '12345678',
                'estado': 'EMITIDO',
                'hora': '09:00:00',
              },
            ]),
            200,
          );
        });
        addTearDown(cliente.close);
        final agenda = AgendaMedica(
          seleccion: SeleccionAgendaMedica(fecha: DateTime(2026, 10, 26)),
          repositorio: AgendaMedicaRepositoryHttp(
            ApiClient(
              tokenProvider: const TokenProviderFijo('token-test'),
              cliente: cliente,
            ),
          ),
        );
        addTearDown(agenda.seleccion.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.claro,
            home: Scaffold(
              body: ListadoTurnosView(
                agenda: agenda,
                repositorio: _TurnoRepoFake(),
                repositorioEspecialidades: _EspecialidadRepoFake(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Error al consultar pacientes.'), findsOneWidget);
        expect(find.text('1 turno · 0 reservas'), findsNothing);
        await tester.ensureVisible(find.text('Reintentar pacientes'));
        await tester.tap(find.text('Reintentar pacientes'));
        await tester.pumpAndSettle();
        final lunes = find.widgetWithText(ListTile, 'Lunes 26/10/2026');
        await tester.ensureVisible(lunes);
        await tester.tap(lunes);
        await tester.pumpAndSettle();
        // La reserva del backend se muestra (con su cédula) en el grupo de
        // su turno, solo para ver quién reservó.
        await tester.ensureVisible(find.text('Paciente de la agenda real'));
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('grupo-turno-51')),
            matching: find.text('Paciente de la agenda real'),
          ),
          findsOneWidget,
        );
        expect(find.textContaining('CI 12345678'), findsOneWidget);
        final fila = tester.widget<ListTile>(
          find.byKey(const ValueKey('reserva-dia-101')),
        );
        expect(fila.onTap, isNull);
        expect(fechas, ['2026-10-26', '2026-10-26']);
        await tester.ensureVisible(find.byType(TextField).first);
        await tester.enterText(find.byType(TextField).first, '1');
        await tester.ensureVisible(find.text('Filtrar días'));
        await tester.tap(find.text('Filtrar días'));
        await tester.pumpAndSettle();
        expect(fechas, hasLength(2));
        await tester.ensureVisible(find.byTooltip('Semana siguiente'));
        await tester.tap(find.byTooltip('Semana siguiente'));
        await tester.pumpAndSettle();
        expect(fechas.last, '2026-11-02');
        expect(agenda.seleccion.diaSeleccionado, isNull);
        expect(find.text('Mínimo: 1 reservas/día'), findsOneWidget);
        expect(
          find.text(
            'No hay días que cumplan el rango de reservas en esta semana.',
          ),
          findsOneWidget,
        );
        expect(find.text('Paciente de la agenda real'), findsNothing);
        await tester.ensureVisible(find.text('Limpiar filtro'));
        await tester.tap(find.text('Limpiar filtro'));
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(ListTile, 'Lunes 2/11/2026'),
          findsOneWidget,
        );
        expect(find.text('1 turno · 0 reservas'), findsOneWidget);
        expect(fechas, hasLength(3));
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final ancho in [320.0, 420.0, 768.0, 1280.0]) {
    testWidgets(
      'filtra el total diario de la semana, sumando todos sus turnos, en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final repoTurnos = _TurnoRepoFake();
        repoTurnos.turnos.addAll([
          Turno.fromJson(const {
            'id': 53,
            'diaSemana': 'MIERCOLES',
            'horaInicio': '09:00:00',
            'horaFin': '12:00:00',
            'medicoId': 17,
            'especialidadId': 5,
            'consultorioId': 3,
            'capacidadMaxima': 6,
            'estado': 'HABILITADO',
            'cantidadReservas': 100,
          }),
          Turno.fromJson(const {
            'id': 54,
            'diaSemana': 'LUNES',
            'horaInicio': '14:00:00',
            'horaFin': '17:00:00',
            'medicoId': 17,
            'especialidadId': 4,
            'consultorioId': 3,
            'capacidadMaxima': 6,
            'estado': 'HABILITADO',
            'cantidadReservas': 4,
          }),
          Turno.fromJson(const {
            'id': 55,
            'diaSemana': 'VIERNES',
            'horaInicio': '09:00:00',
            'horaFin': '12:00:00',
            'medicoId': 17,
            'especialidadId': 4,
            'consultorioId': 3,
            'capacidadMaxima': 6,
            'estado': 'HABILITADO',
            'cantidadReservas': 50,
          }),
        ]);
        final agenda = AgendaMedica(
          seleccion: SeleccionAgendaMedica(fecha: DateTime(2026, 10, 26)),
          reservas: [
            for (var i = 0; i < 7; i++)
              lectura.ReservaOrden(
                id: 100 + i,
                turnoId: i < 3 ? 51 : 54,
                fecha: DateTime(2026, 10, 26),
                numero: i + 1,
                paciente: 'Paciente de prueba $i',
              ),
            lectura.ReservaOrden(
              id: 200,
              turnoId: 53,
              fecha: DateTime(2026, 10, 28),
              numero: 1,
            ),
            lectura.ReservaOrden(
              id: 300,
              turnoId: 51,
              fecha: DateTime(2026, 11, 2),
              numero: 1,
              paciente: 'Paciente de otra semana',
            ),
            lectura.ReservaOrden(
              id: 400,
              turnoId: 99,
              fecha: DateTime(2026, 10, 26),
              numero: 1,
              paciente: 'Paciente de otro turno',
            ),
          ],
        );
        addTearDown(agenda.seleccion.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.claro,
            home: Scaffold(
              body: ListadoTurnosView(
                agenda: agenda,
                repositorio: repoTurnos,
                repositorioEspecialidades: _EspecialidadRepoFake(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Turnos asignados'), findsNothing);
        expect(find.text('2 turnos · 7 reservas'), findsOneWidget);
        expect(find.text('1 turno · 1 reserva'), findsOneWidget);
        expect(find.text('1 turno · 0 reservas'), findsOneWidget);
        expect(find.text('Sin filtros de reservas'), findsOneWidget);
        expect(
          tester.getTopLeft(find.textContaining('Semana del')).dy,
          lessThan(tester.getTopLeft(find.text('Reservas por día')).dy),
        );
        expect(
          tester.getTopLeft(find.text('Reservas por día')).dy,
          lessThan(tester.getTopLeft(find.text('Turnos de la semana')).dy),
        );
        final lunes = find.widgetWithText(ListTile, 'Lunes 26/10/2026');
        await tester.ensureVisible(lunes);
        await tester.tap(lunes);
        await tester.pumpAndSettle();

        Future<void> filtrar(String minimo, String maximo) async {
          await tester.ensureVisible(find.byType(TextField).first);
          await tester.enterText(find.byType(TextField).first, minimo);
          await tester.ensureVisible(find.byType(TextField).at(1));
          await tester.enterText(find.byType(TextField).at(1), maximo);
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Filtrar días'));
          await tester.tap(find.text('Filtrar días'));
          await tester.pumpAndSettle();
        }

        // Ningún turno tiene 5 consultas por separado; el lunes sí suma 7.
        await filtrar('5', '7');
        expect(lunes, findsOneWidget);
        expect(find.textContaining('Miércoles '), findsNothing);
        expect(find.textContaining('Viernes '), findsNothing);
        expect(find.text('Mínimo: 5 reservas/día'), findsOneWidget);
        expect(find.text('Máximo: 7 reservas/día'), findsOneWidget);
        expect(find.text('7 reservas para este día'), findsOneWidget);
        expect(find.text('Paciente de prueba 0'), findsOneWidget);
        await tester.ensureVisible(find.text('7 reservas para este día'));
        await tester.scrollUntilVisible(
          find.text('Paciente de prueba 6'),
          200,
          scrollable: find.descendant(
            of: find.byType(ConsultasDiaView),
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.text('Paciente de prueba 6'), findsOneWidget);
        expect(find.text('Paciente de otra semana'), findsNothing);
        expect(find.text('Paciente de otro turno'), findsNothing);
        expect(repoTurnos.llamadasFiltro, [
          (minimoReservas: null, maximoReservas: null),
        ]);

        await filtrar('9', '1');
        expect(
          find.text('El mínimo no puede superar al máximo.'),
          findsOneWidget,
        );
        expect(find.text('Mínimo: 5 reservas/día'), findsOneWidget);
        expect(lunes, findsOneWidget);
        // Los límites son inclusivos y los días sin consultas cuentan como cero.
        await filtrar('7', '7');
        expect(lunes, findsOneWidget);
        await filtrar('', '0');
        expect(lunes, findsNothing);
        expect(find.textContaining('Miércoles '), findsNothing);
        final viernes = find.widgetWithText(ListTile, 'Viernes 30/10/2026');
        expect(viernes, findsOneWidget);
        expect(find.text('7 reservas para este día'), findsNothing);
        await tester.ensureVisible(viernes);
        await tester.tap(viernes);
        await tester.pumpAndSettle();
        expect(find.text('0 reservas para este día'), findsOneWidget);
        expect(find.text('Nadie reservó en este turno.'), findsOneWidget);

        await tester.ensureVisible(find.text('Limpiar filtro'));
        await tester.tap(find.text('Limpiar filtro'));
        await tester.pumpAndSettle();
        expect(find.text('Sin filtros de reservas'), findsOneWidget);
        expect(lunes, findsOneWidget);
        expect(find.textContaining('Miércoles '), findsOneWidget);
        expect(repoTurnos.llamadasFiltro, hasLength(1));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
