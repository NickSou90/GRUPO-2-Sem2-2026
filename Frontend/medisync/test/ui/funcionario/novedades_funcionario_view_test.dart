import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/anuncio_repo.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/anuncio.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/funcionario/novedades/novedades_funcionario_view.dart';

class _AnuncioRepositoryFake implements AnuncioRepository {
  final publicaciones = <({String titulo, String? texto, int imagenes})>[];
  List<Anuncio> anuncios = const [];

  @override
  Future<List<Anuncio>> listar() async => anuncios;

  @override
  Future<Anuncio> publicar({
    required String titulo,
    required String? texto,
    required List<ImagenAnuncioAdjunta> imagenes,
  }) async {
    publicaciones.add((
      titulo: titulo,
      texto: texto,
      imagenes: imagenes.length,
    ));
    return Anuncio(
      id: publicaciones.length,
      titulo: titulo,
      texto: texto ?? '',
      fechaPublicacion: DateTime(2026, 11, 2),
    );
  }
}

SesionActual _sesion(Perfil perfil) => SesionActual()
  ..guardar(
    Sesion(
      tokenAcceso: 'jwt-de-prueba',
      tokenRefresco: null,
      usuarioId: '17',
      correo: 'usuario@example.com',
      nombreCompleto: 'Usuario de prueba',
      perfil: perfil,
    ),
  );

void main() {
  testWidgets('carga anuncios públicos sin una sesión iniciada', (
    tester,
  ) async {
    final repositorio = _AnuncioRepositoryFake()
      ..anuncios = [
        Anuncio(
          id: 8,
          titulo: 'Aviso público',
          texto: 'Disponible para todos.',
          fechaPublicacion: DateTime(2026, 11, 2),
        ),
      ];
    final modelo = NovedadesViewModel(repositorio: repositorio);
    addTearDown(modelo.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: ListenableBuilder(
            listenable: modelo,
            builder: (context, _) => Text(
              modelo.novedades.isEmpty
                  ? 'Sin anuncios'
                  : modelo.novedades.first.titulo,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aviso público'), findsOneWidget);
  });

  testWidgets('solo funcionario ve la opción para publicar', (tester) async {
    final sesion = _sesion(Perfil.MEDICO);
    addTearDown(sesion.dispose);
    final repositorio = _AnuncioRepositoryFake();
    final modelo = NovedadesViewModel(sesion: sesion, repositorio: repositorio);
    addTearDown(modelo.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: NovedadesFuncionarioView(modelo: modelo, sesion: sesion),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Crear novedad'), findsNothing);
  });

  testWidgets('funcionario puede publicar una novedad de texto', (
    tester,
  ) async {
    final sesion = _sesion(Perfil.FUNCIONARIO);
    addTearDown(sesion.dispose);
    final repositorio = _AnuncioRepositoryFake();
    final modelo = NovedadesViewModel(sesion: sesion, repositorio: repositorio);
    addTearDown(modelo.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: NovedadesFuncionarioView(modelo: modelo, sesion: sesion),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear novedad'));
    await tester.pumpAndSettle();

    expect(find.text('Agregar imágenes'), findsOneWidget);
    expect(
      find.text('Hasta 5 imágenes JPG, PNG o WEBP (máximo 5 MB cada una).'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextFormField).first, 'Aviso');
    await tester.enterText(find.byType(TextFormField).last, 'Texto del aviso');
    await tester.tap(find.text('Publicar'));
    await tester.pumpAndSettle();

    expect(repositorio.publicaciones.single.titulo, 'Aviso');
    expect(repositorio.publicaciones.single.texto, 'Texto del aviso');
    expect(find.text('Aviso'), findsOneWidget);
    expect(find.text('02/11/2026'), findsOneWidget);
  });

  testWidgets('exige título y texto o por lo menos una imagen', (tester) async {
    final sesion = _sesion(Perfil.FUNCIONARIO);
    addTearDown(sesion.dispose);
    final repositorio = _AnuncioRepositoryFake();
    final modelo = NovedadesViewModel(sesion: sesion, repositorio: repositorio);
    addTearDown(modelo.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: NovedadesFuncionarioView(modelo: modelo, sesion: sesion),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear novedad'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Aviso');
    await tester.tap(find.text('Publicar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Escribí un texto o adjuntá al menos una imagen.'),
      findsOneWidget,
    );
    expect(repositorio.publicaciones, isEmpty);
  });
}
