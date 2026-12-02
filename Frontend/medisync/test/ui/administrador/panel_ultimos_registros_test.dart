import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/consultorio_repo.dart';
import 'package:medisync/data/repositories/csv_import_repo.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/ui/administrador/alta_consultorios/alta_consultorios_view.dart';
import 'package:medisync/ui/administrador/componentes_admin/panel_ultimos_registros.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

const _items = <ItemUltimoRegistro>[
  (titulo: 'Uno', detalle: 'Detalle uno', etiqueta: 'Activo'),
  (titulo: 'Dos', detalle: null, etiqueta: null),
  (titulo: 'Tres', detalle: null, etiqueta: null),
  (titulo: 'Cuatro', detalle: null, etiqueta: null),
];

class _ConsultoriosFijos implements ConsultorioRepository {
  @override
  Future<Consultorio> darAlta({
    required int numero,
    required int piso,
    String? ubicacion,
  }) => throw UnimplementedError();

  @override
  Future<List<Consultorio>> listar() async => const [
    Consultorio(id: 1, numero: 3, piso: 0, ubicacion: ''),
    Consultorio(id: 7, numero: 202, piso: 2, ubicacion: 'Ala Norte'),
    Consultorio(id: 9, numero: 104, piso: 1, ubicacion: ''),
    Consultorio(id: 4, numero: 101, piso: 1, ubicacion: ''),
  ];
}

class _CsvSinUso implements CsvImportRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Future<void> _abrir(WidgetTester tester, Widget hijo, {double ancho = 1280}) {
  tester.view.physicalSize = Size(ancho, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(body: SingleChildScrollView(child: hijo)),
    ),
  );
}

void main() {
  testWidgets('Muestra los tres primeros, solo lectura, y el enlace', (
    tester,
  ) async {
    var abrioListado = false;
    await _abrir(
      tester,
      PanelUltimosRegistros(
        titulo: 'Últimos registrados',
        textoVacio: 'Vacío',
        cargar: () async => _items,
        onVerListado: () => abrioListado = true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Uno'), findsOneWidget);
    expect(find.text('Detalle uno'), findsOneWidget);
    expect(find.text('Activo'), findsOneWidget);
    expect(find.text('Tres'), findsOneWidget);
    expect(find.text('Cuatro'), findsNothing);
    // Sin acciones de edición ni borrado.
    expect(find.byIcon(Icons.delete_outline), findsNothing);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.byType(IconButton), findsNothing);

    await tester.tap(find.text(PanelUltimosRegistros.textoVerListado));
    expect(abrioListado, isTrue);
  });

  testWidgets('Avisa si no hay registros o si falla la carga', (tester) async {
    await _abrir(
      tester,
      PanelUltimosRegistros(
        titulo: 'Últimos',
        textoVacio: 'Todavía no hay registros.',
        cargar: () async => const [],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Todavía no hay registros.'), findsOneWidget);

    await _abrir(
      tester,
      PanelUltimosRegistros(
        key: const ValueKey('otro'),
        titulo: 'Últimos',
        textoVacio: 'Vacío',
        cargar: () async => throw Exception('sin red'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(PanelUltimosRegistros.textoError), findsOneWidget);
  });

  testWidgets('Recarga cuando cambia la versión', (tester) async {
    var cargas = 0;
    Widget panel(int version) => PanelUltimosRegistros(
      titulo: 'Últimos',
      textoVacio: 'Vacío',
      version: version,
      cargar: () async {
        cargas++;
        return [(titulo: 'Carga $cargas', detalle: null, etiqueta: null)];
      },
    );
    await _abrir(tester, panel(0));
    await tester.pumpAndSettle();
    expect(find.text('Carga 1'), findsOneWidget);

    await _abrir(tester, panel(1));
    await tester.pumpAndSettle();
    expect(find.text('Carga 2'), findsOneWidget);
  });

  test('Formatea consultorios y estados', () {
    expect(tituloConsultorio(104, 1), 'Consultorio 104 - Piso 1');
    expect(tituloConsultorio(3, 0), 'Consultorio 3 - Planta Baja');
    expect(estadoLegible('ACTIVO'), 'Activo');
    expect(estadoLegible('PENDIENTE_REGISTRO'), 'Pendiente registro');
    expect(estadoLegible(null), isNull);
    expect(estadoLegible('  '), isNull);
  });

  for (final ancho in [320.0, 800.0, 1280.0]) {
    testWidgets('Alta de Consultorios muestra el panel sin desbordes en '
        '$ancho', (tester) async {
      await _abrir(
        tester,
        AltaConsultoriosView(
          repositorio: _ConsultoriosFijos(),
          repositorioCsv: _CsvSinUso(),
        ),
        ancho: ancho,
      );
      await tester.pumpAndSettle();

      expect(find.text('Últimos consultorios registrados'), findsOneWidget);
      // Del más nuevo al más viejo (id descendente), solo tres.
      final nuevo = tester.getTopLeft(find.text('Consultorio 104 - Piso 1'));
      final medio = tester.getTopLeft(find.text('Consultorio 202 - Piso 2'));
      final viejo = tester.getTopLeft(find.text('Consultorio 101 - Piso 1'));
      expect(nuevo.dy, lessThan(medio.dy));
      expect(medio.dy, lessThan(viejo.dy));
      expect(find.text('Consultorio 3 - Planta Baja'), findsNothing);

      final formulario = tester.getRect(find.text('Alta de consultorios'));
      final panel = tester.getRect(
        find.byKey(const ValueKey('panel-ultimos-registros')),
      );
      if (ancho >= 1000) {
        expect(panel.left, greaterThan(formulario.right));
      } else {
        expect(panel.top, greaterThan(formulario.bottom));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
