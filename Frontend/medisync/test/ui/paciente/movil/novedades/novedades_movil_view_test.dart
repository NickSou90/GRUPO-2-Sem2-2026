import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/anuncio_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/anuncio.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/novedades/novedades_movil_view.dart';

class _NovedadesFalso implements AnuncioRepository {
  _NovedadesFalso(this.semilla);

  List<Anuncio> semilla;
  ApiError? falla;
  int lecturas = 0;

  @override
  Future<List<Anuncio>> listar() async {
    lecturas++;
    final error = falla;
    if (error != null) throw error;
    return List.unmodifiable(semilla);
  }

  @override
  Future<Anuncio> publicar({
    required String titulo,
    required String? texto,
    required List<ImagenAnuncioAdjunta> imagenes,
  }) => throw UnsupportedError('El falso del test no publica.');

  @override
  Future<Anuncio> editar({
    required int id,
    required String titulo,
    required String? texto,
    required List<String> rutasAEliminar,
    required List<ImagenAnuncioAdjunta> imagenesNuevas,
  }) => throw UnsupportedError('El falso del test no edita.');

  @override
  Future<void> eliminar(int id) =>
      throw UnsupportedError('El falso del test no elimina.');
}

Anuncio _anuncio(int id, String titulo, {String texto = ''}) => Anuncio(
  id: id,
  titulo: titulo,
  texto: texto,
  fechaPublicacion: DateTime(2026, 10, id),
);

Future<void> _montar(WidgetTester tester, NovedadesViewModel modelo) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(body: NovedadesMovilView(modelo: modelo)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Muestra la cartelera completa con título, fecha y texto', (
    tester,
  ) async {
    final modelo = NovedadesViewModel(
      repositorio: _NovedadesFalso([
        _anuncio(3, 'Vacunación antigripal', texto: 'Desde el lunes.'),
        _anuncio(2, 'Nuevo horario'),
      ]),
    );
    addTearDown(modelo.dispose);
    await _montar(tester, modelo);

    expect(find.text('Vacunación antigripal'), findsOneWidget);
    expect(find.text('Desde el lunes.'), findsOneWidget);
    expect(find.text('3 de octubre'), findsOneWidget);
    expect(find.text('Nuevo horario'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Al entrar vuelve a pedir la cartelera', (tester) async {
    final repositorio = _NovedadesFalso([_anuncio(1, 'Aviso')]);
    final modelo = NovedadesViewModel(repositorio: repositorio);
    addTearDown(modelo.dispose);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(repositorio.lecturas, 1);

    await _montar(tester, modelo);
    expect(repositorio.lecturas, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Vacía: muestra el estado vacío', (tester) async {
    final modelo = NovedadesViewModel(repositorio: _NovedadesFalso([]));
    addTearDown(modelo.dispose);
    await _montar(tester, modelo);

    expect(find.text(NovedadesMovilView.textoVacio), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Error: muestra el mensaje y «Reintentar» recarga', (
    tester,
  ) async {
    final repositorio = _NovedadesFalso([_anuncio(1, 'Aviso recuperado')])
      ..falla = const ErrorConexion();
    final modelo = NovedadesViewModel(repositorio: repositorio);
    addTearDown(modelo.dispose);
    await _montar(tester, modelo);

    expect(find.text('No se pudo conectar con el servidor.'), findsOneWidget);

    repositorio.falla = null;
    await tester.tap(find.byKey(const Key('novedades-movil-reintentar')));
    await tester.pumpAndSettle();
    expect(find.text('Aviso recuperado'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Deslizar hacia abajo recarga la cartelera', (tester) async {
    final repositorio = _NovedadesFalso([_anuncio(1, 'Primero')]);
    final modelo = NovedadesViewModel(repositorio: repositorio);
    addTearDown(modelo.dispose);
    await _montar(tester, modelo);
    final antes = repositorio.lecturas;

    repositorio.semilla = [
      _anuncio(2, 'Recién publicado'),
      _anuncio(1, 'Primero'),
    ];
    await tester.fling(find.text('Primero'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(repositorio.lecturas, antes + 1);
    expect(find.text('Recién publicado'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
