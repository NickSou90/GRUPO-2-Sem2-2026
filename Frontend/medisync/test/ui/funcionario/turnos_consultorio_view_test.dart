import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/turno_repo.dart';
import 'package:medisync/domain/models/preview_suspension.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/ui/funcionario/turnos_consultorio/turnos_consultorio_view.dart';
import 'package:medisync/ui/funcionario/turnos_consultorio/turnos_consultorio_view_model.dart';

Turno _turno({required int id, required String dia}) => Turno.fromJson({
  'id': id,
  'diaSemana': dia,
  'horaInicio': '09:00:00',
  'horaFin': '12:00:00',
  'medicoId': 17,
  'especialidadId': 4,
  'consultorioId': 2,
  'capacidadMaxima': 6,
  'estado': 'HABILITADO',
});

class _TurnoRepoFake implements TurnoRepo {
  var llamadasDatos = 0;
  final turnos = [_turno(id: 51, dia: 'LUNES'), _turno(id: 52, dia: 'MARTES')];
  final consultorios = const [
    Referencia(id: 2, texto: 'Consultorio 3', numero: 3, piso: 1),
    Referencia(
      id: 4,
      texto: 'Consultorio 4',
      numero: 4,
      piso: 2,
      ubicacion: 'Ala Norte',
    ),
  ];

  @override
  Future<DatosFormularioAlta> obtenerDatosFormularioAlta() async {
    llamadasDatos++;
    return DatosFormularioAlta(
      especialidades: const [Referencia(id: 4, texto: 'Cardiología')],
      consultorios: consultorios,
      medicos: const [Referencia(id: 17, texto: 'Ana Pérez')],
    );
  }

  @override
  Future<List<Turno>> listarTurnosDeConsultorio(int consultorioId) async {
    expect(consultorioId, 2);
    return turnos;
  }

  @override
  Future<List<Turno>> listarTodosLosTurnos({EstadoTurno? estado}) async =>
      const [];

  @override
  Future<List<Turno>> listarTurnosSuspendidosTemporales() async => const [];

  @override
  Future<List<Turno>> listarTurnos({
    int? consultorioId,
    int? especialidadId,
    EstadoTurno? estado,
    int? page,
    int? size,
  }) async => const [];

  @override
  Future<List<Turno>> listarMisTurnos({
    int? minimoReservas,
    int? maximoReservas,
  }) async => const [];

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

void main() {
  testWidgets('filtra los turnos por consultorio y día semanal', (
    tester,
  ) async {
    final repo = _TurnoRepoFake();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TurnosConsultorioView(repositorio: repo)),
      ),
    );
    await tester.pumpAndSettle();

    expect(repo.llamadasDatos, 1);
    await tester.enterText(
      find.byKey(const ValueKey('filtro-nombre-consultorio')),
      'consultorio 3',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('filtro-consultorio')));
    await tester.pumpAndSettle();
    expect(find.text('Consultorio 3 · Piso 1'), findsOneWidget);
    expect(find.text('Consultorio 4 · Ala Norte · Piso 2'), findsNothing);
    await tester.tap(find.text('Consultorio 3 · Piso 1').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('filtro-piso-consultorio')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Piso 1').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('filtro-dia-semana')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Martes').last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Buscar turnos'));
    await tester.pumpAndSettle();

    expect(find.text('Turno #52'), findsOneWidget);
    expect(find.text('Turno #51'), findsNothing);
    expect(find.text('Martes · 09:00 a 12:00'), findsOneWidget);
    expect(find.text('Especialidad: Cardiología'), findsOneWidget);
    expect(find.text('Consultorio 3 · Médico: Ana Pérez'), findsOneWidget);
    expect(find.text('Consultorio 2 · Médico 17'), findsNothing);
  });

  testWidgets('filtra las opciones de consultorio por piso', (tester) async {
    final repo = _TurnoRepoFake();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TurnosConsultorioView(repositorio: repo)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('filtro-piso-consultorio')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Piso 2').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('filtro-consultorio')));
    await tester.pumpAndSettle();

    expect(find.text('Consultorio 4 · Ala Norte · Piso 2'), findsOneWidget);
    expect(find.text('Consultorio 3 · Piso 1'), findsNothing);
  });

  test('ordena los turnos por día y hora, por médico o por especialidad', () async {
    final repo = _TurnoRepoFake();
    repo.turnos
      ..clear()
      ..addAll([
        Turno.fromJson({
          'id': 61,
          'diaSemana': 'MARTES',
          'horaInicio': '08:00:00',
          'horaFin': '10:00:00',
          'medicoId': 17,
          'especialidadId': 4,
          'consultorioId': 2,
          'capacidadMaxima': 6,
          'estado': 'HABILITADO',
        }),
        Turno.fromJson({
          'id': 62,
          'diaSemana': 'LUNES',
          'horaInicio': '14:00:00',
          'horaFin': '16:00:00',
          'medicoId': 18,
          'especialidadId': 5,
          'consultorioId': 2,
          'capacidadMaxima': 6,
          'estado': 'HABILITADO',
        }),
        Turno.fromJson({
          'id': 63,
          'diaSemana': 'LUNES',
          'horaInicio': '09:00:00',
          'horaFin': '11:00:00',
          'medicoId': 17,
          'especialidadId': 4,
          'consultorioId': 2,
          'capacidadMaxima': 6,
          'estado': 'HABILITADO',
        }),
      ]);
    final modelo = TurnosConsultorioViewModel(repo);
    addTearDown(modelo.dispose);
    await modelo.cargarConsultorios();
    modelo.seleccionarConsultorio(2);
    await modelo.buscar();
    List<int> ids() => [for (final turno in modelo.turnos) turno.id];

    // Por defecto: día y hora, de lunes a domingo.
    expect(ids(), [63, 62, 61]);
    modelo.ordenar(OrdenTurnosConsultorio.dia, false);
    expect(ids(), [61, 62, 63]);
    // «Ana Pérez» (17) antes que el médico sin nombre en el catálogo (18).
    modelo.ordenar(OrdenTurnosConsultorio.medico, true);
    expect(ids(), [63, 61, 62]);
    modelo.ordenar(OrdenTurnosConsultorio.especialidad, false);
    expect(ids().first, 62);
    // El filtro por día se mantiene al ordenar.
    modelo.seleccionarDia(DiaSemana.LUNES);
    expect(ids(), [62, 63]);
  });
}
