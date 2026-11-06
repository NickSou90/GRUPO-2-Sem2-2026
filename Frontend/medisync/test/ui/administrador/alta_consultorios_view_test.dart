import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/consultorio_repo.dart';
import 'package:medisync/data/repositories/csv_import_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/reporte_importacion.dart';
import 'package:medisync/ui/administrador/alta_consultorios/alta_consultorios_view.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

class _FakeCsvRepo implements CsvImportRepository {
  @override
  Future<ReporteImportacion> importar({
    required TipoImportacionCsv tipo,
    required String nombreArchivo,
    required dynamic bytes,
  }) async => const ReporteImportacion(
    totalFilas: 0,
    filasDadasDeAlta: 0,
    rechazos: [],
  );
}

class _FakeConsultorioRepo implements ConsultorioRepository {
  _FakeConsultorioRepo({this.errorAlDarAlta});

  final ApiError? errorAlDarAlta;
  final altas = <({int numero, int piso, String? ubicacion})>[];

  @override
  Future<List<Consultorio>> listar() async => const [];

  @override
  Future<Consultorio> darAlta({
    required int numero,
    required int piso,
    String? ubicacion,
  }) async {
    if (errorAlDarAlta != null) {
      throw errorAlDarAlta!;
    }
    altas.add((numero: numero, piso: piso, ubicacion: ubicacion));
    return Consultorio(
      id: 1,
      numero: numero,
      piso: piso,
      ubicacion: ubicacion ?? '',
    );
  }
}

void main() {
  testWidgets('Valida campos obligatorios en AltaConsultoriosView', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeConsultorioRepo();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: AltaConsultoriosView(
            repositorio: repo,
            repositorioCsv: _FakeCsvRepo(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final boton = find.text('Confirmar alta');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(
      find.text('El número de consultorio es obligatorio'),
      findsOneWidget,
    );
    expect(find.text('El piso es obligatorio'), findsOneWidget);
    expect(repo.altas, isEmpty);
  });

  testWidgets('Registra consultorio con éxito y limpia formulario', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeConsultorioRepo();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: AltaConsultoriosView(
            repositorio: repo,
            repositorioCsv: _FakeCsvRepo(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Ej. 101'),
      '105',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Ej. 1'), '1');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Ej. Ala Norte, Sector B...'),
      'Sector Pediatría',
    );

    final boton = find.text('Confirmar alta');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(repo.altas.length, 1);
    expect(repo.altas.first.numero, 105);
    expect(repo.altas.first.piso, 1);
    expect(repo.altas.first.ubicacion, 'Sector Pediatría');

    expect(
      find.text('Consultorio 105 (Piso 1) registrado con éxito.'),
      findsWidgets,
    );
    expect(find.text('105'), findsNothing);
  });

  testWidgets(
    'Maneja error de conflicto (409) de backend sin limpiar formulario',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = _FakeConsultorioRepo(
        errorAlDarAlta: const ErrorConflicto(
          'Ya existe un consultorio con el número 105 en el piso 1',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: AltaConsultoriosView(
              repositorio: repo,
              repositorioCsv: _FakeCsvRepo(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ej. 101'),
        '105',
      );
      await tester.enterText(find.widgetWithText(TextFormField, 'Ej. 1'), '1');

      final boton = find.text('Confirmar alta');
      await tester.ensureVisible(boton);
      await tester.tap(boton);
      await tester.pumpAndSettle();

      expect(
        find.text('Ya existe un consultorio con el número 105 en el piso 1'),
        findsWidgets,
      );
      expect(find.text('105'), findsOneWidget);
    },
  );

  testWidgets('Sin desbordamientos en 320px y 1280px', (tester) async {
    for (final ancho in [320.0, 1280.0]) {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: AltaConsultoriosView(
              repositorio: _FakeConsultorioRepo(),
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
