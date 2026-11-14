import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/anuncio_repo.dart';
import 'package:medisync/domain/models/anuncio.dart';
import 'package:medisync/ui/compartidas/inicio/inicio_view.dart';
import 'package:medisync/ui/compartidas/novedades/grilla_novedades.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

/// Repo que solo lista novedades fijas (sin imágenes: nada toca la red).
class _RepoFijo implements AnuncioRepository {
  _RepoFijo(this._anuncios);

  final List<Anuncio> _anuncios;

  @override
  Future<List<Anuncio>> listar() async => _anuncios;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _anuncios = [
  for (var i = 1; i <= 5; i++)
    Anuncio(
      id: i,
      titulo: 'Novedad $i',
      texto: 'Texto de la novedad $i',
      fechaPublicacion: DateTime(2026, 11, i),
    ),
];

Future<void> _montar(WidgetTester tester, double ancho) async {
  await tester.binding.setSurfaceSize(Size(ancho, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final modelo = NovedadesViewModel(repositorio: _RepoFijo(_anuncios));
  addTearDown(modelo.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        body: SingleChildScrollView(child: GrillaNovedades(modelo: modelo)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

int _porFila(WidgetTester tester) {
  final arriba = tester.getTopLeft(find.text('Novedad 1')).dy;
  return [
    for (var i = 1; i <= 5; i++) tester.getTopLeft(find.text('Novedad $i')).dy,
  ].where((dy) => dy == arriba).length;
}

void main() {
  testWidgets('En pantallas anchas entran 4 novedades por fila', (
    tester,
  ) async {
    await _montar(tester, AppTheme.anchoGrillaCuatroColumnas + 100);
    expect(_porFila(tester), 4);
    expect(find.text('Leer más'), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });

  for (final (ancho, columnas) in [(800.0, 3), (600.0, 2), (320.0, 1)]) {
    testWidgets('En $ancho entran $columnas novedades por fila', (
      tester,
    ) async {
      await _montar(tester, ancho);
      expect(_porFila(tester), columnas);
      expect(tester.takeException(), isNull);
    });
  }

  // El inicio solo muestra las 4 novedades más recientes (mismo orden que
  // el backend: fecha y luego id, descendentes), aunque lleguen desordenadas.
  testWidgets('Con límite muestra solo las más recientes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Anuncio anuncio(int id, int dia) => Anuncio(
      id: id,
      titulo: 'Novedad $id',
      texto: '',
      fechaPublicacion: DateTime(2026, 11, dia),
    );
    final modelo = NovedadesViewModel(
      repositorio: _RepoFijo([
        anuncio(1, 1),
        anuncio(6, 9),
        anuncio(2, 3),
        anuncio(5, 7),
        anuncio(3, 7),
        anuncio(4, 2),
      ]),
    );
    addTearDown(modelo.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: SingleChildScrollView(
            child: GrillaNovedades(modelo: modelo, limite: 4),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Leer más'), findsNWidgets(4));
    final orden = [6, 5, 3, 2];
    for (var i = 0; i < orden.length; i++) {
      expect(find.text('Novedad ${orden[i]}'), findsOneWidget);
      if (i > 0) {
        expect(
          tester.getTopLeft(find.text('Novedad ${orden[i]}')).dx,
          greaterThan(
            tester.getTopLeft(find.text('Novedad ${orden[i - 1]}')).dx,
          ),
        );
      }
    }
    expect(find.text('Novedad 4'), findsNothing);
    expect(find.text('Novedad 1'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('El inicio muestra solo las últimas 4 novedades', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final modelo = NovedadesViewModel(
      repositorio: _RepoFijo([
        for (var i = 6; i >= 1; i--)
          Anuncio(
            id: i,
            titulo: 'Novedad $i',
            texto: '',
            fechaPublicacion: DateTime(2026, 11, i),
          ),
      ]),
    );
    addTearDown(modelo.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: InicioView(novedades: modelo),
      ),
    );
    await tester.pumpAndSettle();

    expect(cantidadNovedadesInicio, 4);
    expect(find.text('Leer más'), findsNWidgets(4));
    for (final id in [6, 5, 4, 3]) {
      expect(find.text('Novedad $id'), findsOneWidget);
    }
    expect(find.text('Novedad 2'), findsNothing);
    expect(find.text('Novedad 1'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
