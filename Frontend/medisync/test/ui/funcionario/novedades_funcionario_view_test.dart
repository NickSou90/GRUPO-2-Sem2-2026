import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/anuncio_repo.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/anuncio.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/ui/compartidas/novedades/carrusel_medios.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/funcionario/novedades/novedades_funcionario_view.dart';
import 'package:medisync/ui/funcionario/novedades/reglas_archivos_novedad.dart';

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

  final ediciones =
      <({int id, String titulo, String? texto, List<String> rutasAEliminar})>[];
  final eliminados = <int>[];

  @override
  Future<Anuncio> editar({
    required int id,
    required String titulo,
    required String? texto,
    required List<String> rutasAEliminar,
    required List<ImagenAnuncioAdjunta> imagenesNuevas,
  }) async {
    ediciones.add((
      id: id,
      titulo: titulo,
      texto: texto,
      rutasAEliminar: rutasAEliminar,
    ));
    final anterior = anuncios.firstWhere((anuncio) => anuncio.id == id);
    final medios = anterior.medios
        .where((medio) => !rutasAEliminar.contains(medio.ruta))
        .toList();
    return Anuncio(
      id: id,
      titulo: titulo,
      texto: texto ?? '',
      fechaPublicacion: anterior.fechaPublicacion,
      urlsImagenes: [for (final medio in medios) medio.url],
      medios: medios,
    );
  }

  @override
  Future<void> eliminar(int id) async => eliminados.add(id);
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

    expect(find.text('Agregar imágenes o videos'), findsOneWidget);
    expect(find.text(ReglasArchivosNovedad.ayuda), findsOneWidget);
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
      find.text('Escribe un texto o adjunta al menos una imagen o video.'),
      findsOneWidget,
    );
    expect(repositorio.publicaciones, isEmpty);
  });

  group('editar y eliminar (RF-19)', () {
    Anuncio conImagenes() => Anuncio(
      id: 8,
      titulo: 'Vacunación',
      texto: 'Desde el lunes.',
      fechaPublicacion: DateTime(2026, 11, 2),
      urlsImagenes: const ['https://cdn/c/0.jpg', 'https://cdn/c/1.mp4'],
      medios: const [
        MedioAnuncio(url: 'https://cdn/c/0.jpg', ruta: 'c/0.jpg'),
        MedioAnuncio(
          url: 'https://cdn/c/1.mp4',
          ruta: 'c/1.mp4',
          esVideo: true,
        ),
      ],
    );

    Future<_AnuncioRepositoryFake> abrir(
      WidgetTester tester,
      Perfil perfil,
    ) async {
      final sesion = _sesion(perfil);
      addTearDown(sesion.dispose);
      final repositorio = _AnuncioRepositoryFake()..anuncios = [conImagenes()];
      final modelo = NovedadesViewModel(
        sesion: sesion,
        repositorio: repositorio,
      );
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
      return repositorio;
    }

    testWidgets('solo el funcionario ve los botones de editar y eliminar', (
      tester,
    ) async {
      await abrir(tester, Perfil.MEDICO);

      expect(find.byTooltip('Editar novedad'), findsNothing);
      expect(find.byTooltip('Eliminar novedad'), findsNothing);
    });

    testWidgets('los botones muestran un lápiz y una papelera', (tester) async {
      await abrir(tester, Perfil.FUNCIONARIO);

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('editar-novedad-8')),
          matching: find.byIcon(Icons.edit_outlined),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('eliminar-novedad-8')),
          matching: find.byIcon(Icons.delete_outline),
        ),
        findsOneWidget,
      );
      // el video (segundo archivo del carrusel) va al reproductor, no a una
      // imagen; en los tests no hay reproductor de plataforma, así que tiene
      // que mostrar el aviso en lugar de quedarse cargando
      await tester.tap(find.byTooltip('Imagen siguiente'));
      await tester.pumpAndSettle();
      expect(find.text('No se pudo reproducir el video.'), findsOneWidget);
    });

    testWidgets('las fotos van en carrusel y el texto queda debajo', (
      tester,
    ) async {
      await abrir(tester, Perfil.FUNCIONARIO);

      expect(find.byType(CarruselMedios), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Desde el lunes.')).dy,
        greaterThan(tester.getBottomLeft(find.byType(PageView)).dy),
      );
    });

    testWidgets('eliminar pide confirmación y cancelar no borra nada', (
      tester,
    ) async {
      final repositorio = await abrir(tester, Perfil.FUNCIONARIO);

      await tester.tap(find.byTooltip('Eliminar novedad'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('¿Quieres eliminar «Vacunación»?'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(repositorio.eliminados, isEmpty);
      expect(find.text('Vacunación'), findsOneWidget);
    });

    testWidgets('eliminar confirmado la saca de la lista', (tester) async {
      final repositorio = await abrir(tester, Perfil.FUNCIONARIO);

      await tester.tap(find.byTooltip('Eliminar novedad'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('confirmar-eliminar-novedad')),
      );
      await tester.pumpAndSettle();

      expect(repositorio.eliminados, [8]);
      expect(find.text('Vacunación'), findsNothing);
      expect(find.text('La novedad se eliminó correctamente.'), findsOneWidget);
    });

    testWidgets(
      'editar precarga los datos y permite quitar archivos puntuales',
      (tester) async {
        final repositorio = await abrir(tester, Perfil.FUNCIONARIO);

        await tester.tap(find.byTooltip('Editar novedad'));
        await tester.pumpAndSettle();
        expect(find.text('Editar novedad'), findsOneWidget);
        expect(
          find.widgetWithText(TextFormField, 'Vacunación'),
          findsOneWidget,
        );
        expect(find.text('Imagen publicada'), findsOneWidget);
        expect(find.text('Video publicado'), findsOneWidget);
        // quitar un archivo usa la papelera, no una cruz
        expect(
          find.descendant(
            of: find.byTooltip('Quitar video'),
            matching: find.byIcon(Icons.delete_outline),
          ),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.close), findsNothing);

        await tester.tap(find.byTooltip('Quitar video'));
        await tester.pumpAndSettle();
        expect(find.text('Video publicado'), findsNothing);
        await tester.enterText(
          find.byType(TextFormField).first,
          'Vacunación 2026',
        );
        await tester.tap(find.text('Guardar cambios'));
        await tester.pumpAndSettle();

        final edicion = repositorio.ediciones.single;
        expect(edicion.id, 8);
        expect(edicion.titulo, 'Vacunación 2026');
        expect(edicion.texto, 'Desde el lunes.');
        expect(edicion.rutasAEliminar, ['c/1.mp4']);
        expect(find.text('Vacunación 2026'), findsOneWidget);
        expect(
          find.text('La novedad se actualizó correctamente.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('no deja guardar una novedad sin texto ni archivos', (
      tester,
    ) async {
      final repositorio = await abrir(tester, Perfil.FUNCIONARIO);

      await tester.tap(find.byTooltip('Editar novedad'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, '');
      await tester.tap(find.byTooltip('Quitar imagen'));
      await tester.tap(find.byTooltip('Quitar video'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();

      expect(
        find.text('Escribe un texto o adjunta al menos una imagen o video.'),
        findsOneWidget,
      );
      expect(repositorio.ediciones, isEmpty);
    });

    testWidgets('los botones no desbordan en un celular angosto', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await abrir(tester, Perfil.FUNCIONARIO);

      expect(find.byTooltip('Editar novedad'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
