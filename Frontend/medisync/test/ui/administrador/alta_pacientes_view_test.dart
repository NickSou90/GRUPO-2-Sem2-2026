import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/csv_import_repo.dart';
import 'package:medisync/data/repositories/paciente_repo.dart';
import 'package:medisync/data/repositories/usuario_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/reporte_importacion.dart';
import 'package:medisync/ui/administrador/alta_pacientes/alta_pacientes_view.dart';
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

class _FakePacienteRepo implements PacienteRepository {
  _FakePacienteRepo({this.errorAlDarAlta});

  final ApiError? errorAlDarAlta;
  final altas = <({String cedula, String nombre, String apellido, String email})>[];

  @override
  Future<Paciente> darAlta({
    required String cedula,
    required String nombre,
    required String apellido,
    required String email,
  }) async {
    if (errorAlDarAlta != null) {
      throw errorAlDarAlta!;
    }
    altas.add((cedula: cedula, nombre: nombre, apellido: apellido, email: email));
    return Paciente(
      id: 1,
      cedula: cedula,
      nombre: nombre,
      apellido: apellido,
      email: email,
    );
  }
}

/// Usuarios del panel «Últimos pacientes registrados»: devuelve como
/// pacientes las altas que registró [_FakePacienteRepo].
class _FakeUsuarioRepo implements UsuarioRepository {
  _FakeUsuarioRepo(this.pacientes);

  final _FakePacienteRepo pacientes;

  @override
  Future<List<Usuario>> listar() async => [
    for (final (i, alta) in pacientes.altas.indexed)
      Usuario(
        id: i + 1,
        cedula: alta.cedula,
        nombre: alta.nombre,
        apellido: alta.apellido,
        email: alta.email,
        perfil: Perfil.paciente,
        estado: 'ACTIVO',
      ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  testWidgets('Valida campos obligatorios y formato en AltaPacientesView', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakePacienteRepo();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: AltaPacientesView(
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

    expect(find.text('Obligatorio'), findsNWidgets(2));
    expect(find.text('La cédula es obligatoria'), findsOneWidget);
    expect(find.text('El correo es obligatorio'), findsOneWidget);
    expect(repo.altas, isEmpty);
  });

  testWidgets('Registra paciente con éxito, actualiza lista y limpia formulario', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakePacienteRepo();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: AltaPacientesView(
            repositorio: repo,
            repositorioUsuarios: _FakeUsuarioRepo(repo),
            repositorioCsv: _FakeCsvRepo(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Todavía no hay pacientes registrados.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Nombre'), 'Lucía');
    await tester.enterText(find.widgetWithText(TextFormField, 'Apellido'), 'Fernández');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Si la cédula es 1.234.567-8, ingresa: 12345678'),
      '49876543',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'nombre@dominio.com'),
      'lucia.fernandez@correo.uy',
    );

    final boton = find.text('Confirmar alta');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(repo.altas.length, 1);
    expect(repo.altas.first.cedula, '49876543');
    expect(repo.altas.first.nombre, 'Lucía');
    expect(repo.altas.first.apellido, 'Fernández');
    expect(repo.altas.first.email, 'lucia.fernandez@correo.uy');

    expect(find.text('Paciente "Lucía Fernández" incorporado al padrón.'), findsWidgets);
    // El panel de últimos registrados recarga y muestra el alta nueva.
    expect(find.text('Lucía Fernández'), findsOneWidget);
    expect(find.text('CI 49876543'), findsOneWidget);
    expect(find.text('Activo'), findsOneWidget);
  });

  testWidgets('Maneja error de cédula duplicada (409) de backend sin limpiar', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakePacienteRepo(
      errorAlDarAlta: const ErrorConflicto('Ya existe un paciente con la cédula: 49876543'),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: AltaPacientesView(
            repositorio: repo,
            repositorioCsv: _FakeCsvRepo(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Nombre'), 'Lucía');
    await tester.enterText(find.widgetWithText(TextFormField, 'Apellido'), 'Fernández');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Si la cédula es 1.234.567-8, ingresa: 12345678'),
      '49876543',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'nombre@dominio.com'),
      'lucia@correo.uy',
    );

    final boton = find.text('Confirmar alta');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(find.text('Ya existe un paciente con la cédula: 49876543'), findsWidgets);
    expect(find.text('Lucía'), findsOneWidget);
  });

  testWidgets('Sin desbordamientos en 320px y 1280px', (tester) async {
    for (final ancho in [320.0, 1280.0]) {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: AltaPacientesView(
              repositorio: _FakePacienteRepo(),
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
