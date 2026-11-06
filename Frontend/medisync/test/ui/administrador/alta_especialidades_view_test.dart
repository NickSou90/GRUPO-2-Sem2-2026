import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/csv_import_repo.dart';
import 'package:medisync/data/repositories/especialidad_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/reporte_importacion.dart';
import 'package:medisync/ui/administrador/alta_especialidades/alta_especialidades_view.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

class _FakeCsvRepo implements CsvImportRepository {
  @override
  Future<ReporteImportacion> importar({
    required TipoImportacionCsv tipo,
    required String nombreArchivo,
    required dynamic bytes,
  }) async =>
      const ReporteImportacion(totalFilas: 0, filasDadasDeAlta: 0, rechazos: []);
}

class _FakeEspecialidadRepo implements EspecialidadRepository {
  _FakeEspecialidadRepo({this.errorAlDarAlta});

  final ApiError? errorAlDarAlta;
  final altas = <({String nombre, String descripcion, bool requierePase})>[];

  @override
  Future<List<Especialidad>> listar() async => const [];

  @override
  Future<Especialidad> configurarPasePrevio({
    required int especialidadId,
    required bool requierePase,
  }) async =>
      Especialidad(id: especialidadId, nombre: 'Test', descripcion: '', requierePase: requierePase);

  @override
  Future<Especialidad> darAlta({
    required String nombre,
    required String descripcion,
    required bool requierePase,
  }) async {
    if (errorAlDarAlta != null) {
      throw errorAlDarAlta!;
    }
    altas.add((nombre: nombre, descripcion: descripcion, requierePase: requierePase));
    return Especialidad(
      id: 1,
      nombre: nombre,
      descripcion: descripcion,
      requierePase: requierePase,
    );
  }
}

void main() {
  setUp(() {});

  testWidgets('Valida campos obligatorios en AltaEspecialidadesView', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeEspecialidadRepo();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: AltaEspecialidadesView(
            repositorio: repo,
            repositorioCsv: _FakeCsvRepo(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Intentar confirmar sin completar nombre
    final boton = find.text('Confirmar Alta');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(find.text('El nombre de la especialidad es obligatorio'), findsOneWidget);
    expect(repo.altas, isEmpty);
  });

  testWidgets('Registra especialidad con éxito y limpia formulario', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeEspecialidadRepo();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: AltaEspecialidadesView(
            repositorio: repo,
            repositorioCsv: _FakeCsvRepo(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Ej. Neurología, Traumatología...'),
      'Cardiología',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Breve detalle sobre el alcance de la especialidad médica...'),
      'Atención cardiovascular especializada',
    );

    // Switch requiere pase
    final switchWidget = find.byType(Switch);
    await tester.ensureVisible(switchWidget);
    await tester.tap(switchWidget);
    await tester.pumpAndSettle();

    final boton = find.text('Confirmar Alta');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(repo.altas.length, 1);
    expect(repo.altas.first.nombre, 'Cardiología');
    expect(repo.altas.first.descripcion, 'Atención cardiovascular especializada');
    expect(repo.altas.first.requierePase, isTrue);

    expect(find.text('Especialidad "Cardiología" registrada con éxito.'), findsWidgets);
    expect(find.text('Cardiología'), findsNothing);
  });

  testWidgets('Maneja error de conflicto (409) de backend sin limpiar formulario', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeEspecialidadRepo(
      errorAlDarAlta: const ErrorConflicto('Ya existe una especialidad con el nombre: Cardiología'),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: AltaEspecialidadesView(
            repositorio: repo,
            repositorioCsv: _FakeCsvRepo(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Ej. Neurología, Traumatología...'),
      'Cardiología',
    );

    final boton = find.text('Confirmar Alta');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(find.text('Ya existe una especialidad con el nombre: Cardiología'), findsWidgets);
    expect(find.text('Cardiología'), findsOneWidget);
  });

  testWidgets('Sin desbordamientos en 320px y 1280px', (tester) async {
    for (final ancho in [320.0, 1280.0]) {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: AltaEspecialidadesView(
              repositorio: _FakeEspecialidadRepo(),
              repositorioCsv: _FakeCsvRepo(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    }
  });
}
