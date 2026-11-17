import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/turno_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/preview_suspension.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/ui/funcionario/habilitar_turno/habilitar_turno_view.dart';
import 'package:medisync/ui/funcionario/habilitar_turno/habilitar_turno_view_model.dart';

Turno _turno({int id = 41, String estado = 'SUSPENDIDO_TEMPORAL'}) =>
    Turno.fromJson({
      'id': id,
      'diaSemana': 'LUNES',
      'horaInicio': '09:00:00',
      'horaFin': '12:00:00',
      'medicoId': 17,
      'especialidadId': 4,
      'consultorioId': 2,
      'capacidadMaxima': 6,
      'estado': estado,
    });

class _TurnoRepoFake implements TurnoRepo {
  _TurnoRepoFake({List<Turno>? turnos, this.error})
    : turnos = turnos ?? [_turno()];

  List<Turno> turnos;
  final ApiError? error;
  var llamadasHabilitar = 0;
  ({int turnoId, DiaSemana diaSemana, String horaInicio, String horaFin})?
  habilitacionRecibida;

  @override
  Future<List<Turno>> listarTurnosSuspendidosTemporales() async => turnos;

  @override
  Future<List<Turno>> listarTurnosDeConsultorio(int consultorioId) async =>
      const [];

  @override
  Future<List<Turno>> listarTodosLosTurnos({EstadoTurno? estado}) async =>
      const [];

  @override
  Future<Turno> habilitarTurno({
    required int turnoId,
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
  }) async {
    llamadasHabilitar++;
    habilitacionRecibida = (
      turnoId: turnoId,
      diaSemana: diaSemana,
      horaInicio: horaInicio,
      horaFin: horaFin,
    );
    if (error != null) throw error!;
    return _turno(id: turnoId, estado: 'HABILITADO');
  }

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
}

void main() {
  test('valida la franja antes de pedir la habilitación', () async {
    final repo = _TurnoRepoFake();
    final modelo = HabilitarTurnoViewModel(repo);
    addTearDown(modelo.dispose);
    await modelo.cargar();

    await modelo.habilitar(
      turnoId: 41,
      diaSemana: DiaSemana.LUNES,
      horaInicio: const TimeOfDay(hour: 9, minute: 15),
      horaFin: const TimeOfDay(hour: 12, minute: 0),
    );

    expect(repo.llamadasHabilitar, 0);
    expect(modelo.error, contains('en punto o y media'));
    expect(modelo.turnos, hasLength(1));
  });

  test('habilita el turno y lo quita de la lista tras éxito', () async {
    final repo = _TurnoRepoFake();
    final modelo = HabilitarTurnoViewModel(repo);
    addTearDown(modelo.dispose);
    await modelo.cargar();

    await modelo.habilitar(
      turnoId: 41,
      diaSemana: DiaSemana.MARTES,
      horaInicio: const TimeOfDay(hour: 10, minute: 30),
      horaFin: const TimeOfDay(hour: 13, minute: 0),
    );

    expect(repo.habilitacionRecibida, (
      turnoId: 41,
      diaSemana: DiaSemana.MARTES,
      horaInicio: '10:30:00',
      horaFin: '13:00:00',
    ));
    expect(modelo.turnos, isEmpty);
    expect(modelo.mensaje, contains('quedó habilitado'));
  });

  test('conserva el turno y muestra conflictos del backend', () async {
    final repo = _TurnoRepoFake(
      error: const ErrorConflicto(
        'El médico ya tiene un turno en ese día y horario.',
        409,
      ),
    );
    final modelo = HabilitarTurnoViewModel(repo);
    addTearDown(modelo.dispose);
    await modelo.cargar();

    await modelo.habilitar(
      turnoId: 41,
      diaSemana: DiaSemana.MARTES,
      horaInicio: const TimeOfDay(hour: 10, minute: 30),
      horaFin: const TimeOfDay(hour: 13, minute: 0),
    );

    expect(modelo.turnos, hasLength(1));
    expect(modelo.error, contains('El médico ya tiene un turno'));
  });

  testWidgets('muestra los turnos y permite habilitarlos', (tester) async {
    final repo = _TurnoRepoFake();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HabilitarTurnoView(repositorio: repo)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Turno #41'), findsOneWidget);
    expect(find.text('Día semanal'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Habilitar turno'));
    await tester.pumpAndSettle();

    expect(repo.llamadasHabilitar, 1);
    expect(find.text('El turno #41 quedó habilitado.'), findsOneWidget);
    expect(
      find.text('No hay turnos suspendidos temporalmente.'),
      findsOneWidget,
    );
  });
}
