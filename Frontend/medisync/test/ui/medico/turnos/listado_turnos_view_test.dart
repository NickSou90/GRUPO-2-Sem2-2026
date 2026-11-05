import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/especialidad_repo.dart';
import 'package:medisync/data/repositories/turno_repo.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/preview_suspension.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/turnos/listado_turnos_view.dart';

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
    return turnos;
  }

  @override
  Future<List<Turno>> listarTurnosSuspendidosTemporales() async => const [];

  @override
  Future<List<Turno>> listarTurnosDeConsultorio(int consultorioId) async =>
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
  for (final ancho in [320.0, 420.0, 768.0, 1280.0]) {
    testWidgets(
      'muestra turnos, reservas y filtro de especialidades en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final turnos = _TurnoRepoFake();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.claro,
            home: Scaffold(
              body: ListadoTurnosView(
                repositorio: turnos,
                repositorioEspecialidades: _EspecialidadRepoFake(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Turnos asignados'), findsOneWidget);
        expect(find.text('Lunes · 09:00 a 12:00'), findsOneWidget);
        expect(find.text('3 reservas'), findsOneWidget);
        expect(find.text('Neurología'), findsOneWidget);
        expect(find.text('Requiere pase'), findsOneWidget);
        expect(find.text('No requiere pase'), findsOneWidget);

        await tester.enterText(find.byType(TextField).last, 'neuro');
        await tester.pumpAndSettle();
        expect(find.text('Neurología'), findsOneWidget);
        expect(find.text('Cardiología'), findsNothing);

        await tester.enterText(find.byType(TextField).first, '2');
        await tester.enterText(find.byType(TextField).at(1), '5');
        await tester.ensureVisible(find.text('Filtrar turnos'));
        await tester.tap(find.text('Filtrar turnos'));
        await tester.pumpAndSettle();
        expect(turnos.llamadasFiltro.last, (
          minimoReservas: 2,
          maximoReservas: 5,
        ));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
