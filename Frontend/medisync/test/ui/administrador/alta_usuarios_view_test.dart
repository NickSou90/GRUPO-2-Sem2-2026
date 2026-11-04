import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/csv_import_repo.dart';
import 'package:medisync/data/repositories/especialidad_repo.dart';
import 'package:medisync/data/repositories/usuario_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/reporte_importacion.dart';
import 'package:medisync/ui/administrador/alta_usuarios/alta_usuarios_view.dart';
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

class _FakeEspecialidadRepo implements EspecialidadRepository {
  @override
  Future<List<Especialidad>> listar() async => const [
    Especialidad(
      id: 1,
      nombre: 'Cardiología',
      descripcion: '',
      requierePase: false,
    ),
    Especialidad(
      id: 2,
      nombre: 'Pediatría',
      descripcion: '',
      requierePase: false,
    ),
  ];

  @override
  Future<Especialidad> configurarPasePrevio({
    required int especialidadId,
    required bool requierePase,
  }) async => throw UnimplementedError();

  @override
  Future<Especialidad> darAlta({
    required String nombre,
    required String descripcion,
    required bool requierePase,
  }) async => throw UnimplementedError();
}

class _FakeUsuarioRepo implements UsuarioRepository {
  _FakeUsuarioRepo({this.errorAlDarAlta});

  final ApiError? errorAlDarAlta;
  final altas =
      <
        ({
          Perfil perfil,
          String cedula,
          String nombre,
          String apellido,
          String email,
          int? especialidadId,
        })
      >[];

  @override
  Future<List<Usuario>> listar() async => const [];

  @override
  Future<void> darDeBaja(int usuarioId) async => throw UnimplementedError();

  @override
  Future<Usuario> darAlta({
    required Perfil perfil,
    required String cedula,
    required String nombre,
    required String apellido,
    required String email,
    int? especialidadId,
  }) async {
    if (errorAlDarAlta != null) {
      throw errorAlDarAlta!;
    }
    altas.add((
      perfil: perfil,
      cedula: cedula,
      nombre: nombre,
      apellido: apellido,
      email: email,
      especialidadId: especialidadId,
    ));
    return Usuario(
      id: 1,
      cedula: cedula,
      nombre: nombre,
      apellido: apellido,
      email: email,
      perfil: perfil,
      especialidadId: especialidadId,
    );
  }
}

void main() {
  testWidgets('Registra usuario médico con especialidad obligatoria', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeUsuarioRepo();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: AltaUsuariosView(
            repositorio: repo,
            repositorioEspecialidades: _FakeEspecialidadRepo(),
            repositorioCsv: _FakeCsvRepo(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre'),
      'Gonzalo',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Apellido'),
      'Vázquez',
    );
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Si la cédula es 1.234.567-8, ingresa: 12345678',
      ),
      '31234567',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'nombre@medisync.uy'),
      'gvazquez@medisync.uy',
    );

    final boton = find.text('Confirmar alta');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(repo.altas.length, 1);
    expect(repo.altas.first.perfil, Perfil.medico);
    expect(repo.altas.first.nombre, 'Gonzalo');
    expect(repo.altas.first.apellido, 'Vázquez');
    expect(repo.altas.first.email, 'gvazquez@medisync.uy');
    expect(repo.altas.first.especialidadId, 1);

    expect(
      find.text('Usuario "Gonzalo Vázquez" (Médico) registrado con éxito.'),
      findsWidgets,
    );
    expect(find.text('Gonzalo'), findsNothing);
  });

  testWidgets('Registra funcionario sin especialidad', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeUsuarioRepo();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: AltaUsuariosView(
            repositorio: repo,
            repositorioEspecialidades: _FakeEspecialidadRepo(),
            repositorioCsv: _FakeCsvRepo(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Cambiar a Funcionario
    final tabFuncionario = find.text('Funcionario');
    await tester.ensureVisible(tabFuncionario);
    await tester.tap(tabFuncionario);
    await tester.pumpAndSettle();

    // El dropdown de especialidad no debe estar visible para funcionario
    expect(find.text('Especialidad médica *'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre'),
      'Camila',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Apellido'),
      'Suárez',
    );
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Si la cédula es 1.234.567-8, ingresa: 12345678',
      ),
      '42345678',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'nombre@medisync.uy'),
      'csuarez@medisync.uy',
    );

    final boton = find.text('Confirmar alta');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(repo.altas.length, 1);
    expect(repo.altas.first.perfil, Perfil.funcionario);
    expect(repo.altas.first.especialidadId, isNull);

    expect(
      find.text('Usuario "Camila Suárez" (Funcionario) registrado con éxito.'),
      findsWidgets,
    );
  });

  testWidgets('Maneja error de correo fuera de dominio (400)', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeUsuarioRepo(
      errorAlDarAlta: const ErrorDatosInvalidos(
        'El correo debe pertenecer al dominio institucional @medisync.uy',
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: AltaUsuariosView(
            repositorio: repo,
            repositorioEspecialidades: _FakeEspecialidadRepo(),
            repositorioCsv: _FakeCsvRepo(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre'),
      'Gonzalo',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Apellido'),
      'Vázquez',
    );
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Si la cédula es 1.234.567-8, ingresa: 12345678',
      ),
      '31234567',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'nombre@medisync.uy'),
      'gvazquez@gmail.com',
    );

    final boton = find.text('Confirmar alta');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'El correo debe pertenecer al dominio institucional @medisync.uy',
      ),
      findsWidgets,
    );
    expect(find.text('Gonzalo'), findsOneWidget);
  });

  testWidgets('Sin desbordamientos en 320px y 1280px', (tester) async {
    for (final ancho in [320.0, 1280.0]) {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: AltaUsuariosView(
              repositorio: _FakeUsuarioRepo(),
              repositorioEspecialidades: _FakeEspecialidadRepo(),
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
