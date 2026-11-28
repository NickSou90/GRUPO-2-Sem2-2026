import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/models/anuncio.dart';
import 'package:medisync/ui/compartidas/novedades/carrusel_medios.dart';
import 'package:medisync/ui/compartidas/novedades/controlador_video.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

/// Imagen en memoria de tamaño conocido, identificada por su URL.
class _ImagenDePrueba extends ImageProvider<_ImagenDePrueba> {
  const _ImagenDePrueba(this.url, this.imagen);

  final String url;
  final ui.Image imagen;

  @override
  Future<_ImagenDePrueba> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _ImagenDePrueba key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(
    SynchronousFuture(ImageInfo(image: imagen.clone())),
  );

  @override
  bool operator ==(Object other) =>
      other is _ImagenDePrueba && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

/// Video falso: el test decide cuándo termina.
class _VideoFalso extends ChangeNotifier implements ControladorVideo {
  _VideoFalso({this.proporcionVideo = 1, this.falla = false});

  final double proporcionVideo;
  final bool falla;
  int reproducciones = 0;
  bool _listo = false;
  bool _conError = false;
  bool _reproduciendo = false;
  bool _terminado = false;
  bool _silenciado = false;

  @override
  bool get listo => _listo;
  @override
  bool get conError => _conError;
  @override
  double get proporcion => proporcionVideo;
  @override
  bool get reproduciendo => _reproduciendo;
  @override
  bool get terminado => _terminado;
  @override
  bool get silenciado => _silenciado;

  @override
  Future<void> inicializar() async {
    if (falla) {
      _conError = true;
    } else {
      _listo = true;
      _silenciado = true;
    }
    notifyListeners();
  }

  @override
  Future<void> reproducir() async {
    reproducciones++;
    _terminado = false;
    _reproduciendo = true;
    notifyListeners();
  }

  @override
  Future<void> pausar() async {
    _reproduciendo = false;
    notifyListeners();
  }

  @override
  Future<void> silenciar(bool silenciar) async {
    _silenciado = silenciar;
    notifyListeners();
  }

  void terminar() {
    _reproduciendo = false;
    _terminado = true;
    notifyListeners();
  }

  @override
  Widget construirVista() => const ColoredBox(color: AppTheme.texto);
}

const _ancho = 400.0;

void main() {
  /// Abre el carrusel en una tarjeta de [_ancho] px. Cada archivo es una foto
  /// `(ancho, alto)` o un [_VideoFalso].
  Future<void> abrir(
    WidgetTester tester,
    List<Object> archivos, {
    ThemeData? tema,
  }) async {
    final imagenes = <String, ui.Image>{};
    final videos = <String, _VideoFalso>{};
    final medios = <MedioAnuncio>[];
    for (var i = 0; i < archivos.length; i++) {
      final archivo = archivos[i];
      if (archivo is _VideoFalso) {
        final url = 'https://cdn/c/$i.mp4';
        videos[url] = archivo;
        medios.add(MedioAnuncio(url: url, ruta: url, esVideo: true));
      } else {
        final (ancho, alto) = archivo as (int, int);
        final url = 'https://cdn/c/$i.png';
        imagenes[url] = (await tester.runAsync(
          () => createTestImage(width: ancho, height: alto),
        ))!;
        medios.add(MedioAnuncio(url: url, ruta: url));
      }
    }
    addTearDown(() {
      for (final imagen in imagenes.values) {
        imagen.dispose();
      }
    });
    // cada test usa su propio caché para no heredar tamaños de otro
    imageCache.clear();

    await tester.pumpWidget(
      MaterialApp(
        theme: tema ?? AppTheme.claro,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: _ancho,
              child: CarruselMedios(
                medios: medios,
                proveedorImagen: (url) => _ImagenDePrueba(url, imagenes[url]!),
                crearControladorVideo: (url) => videos[url]!,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  double alto(WidgetTester tester) =>
      tester.getSize(find.byType(PageView)).height;

  group('fotos', () {
    testWidgets('los controles contrastan con sus fondos en tema oscuro', (
      tester,
    ) async {
      await abrir(tester, [
        _VideoFalso(),
        (800, 400),
        (500, 500),
      ], tema: AppTheme.temaInicio(oscuro: true));

      IconButton boton(String tooltip) => tester.widget<IconButton>(
        find
            .ancestor(
              of: find.byTooltip(tooltip),
              matching: find.byType(IconButton),
            )
            .first,
      );

      for (final tooltip in [
        'Imagen anterior',
        'Imagen siguiente',
        'Pausar video',
        'Activar sonido',
      ]) {
        expect(
          boton(tooltip).style!.foregroundColor!.resolve({}),
          AppTheme.texto,
        );
        expect(
          boton(tooltip).style!.backgroundColor!.resolve({}),
          AppTheme.fondoFlechaCarrusel,
        );
      }
    });

    testWidgets(
      'una sola foto: sin flechas ni puntos y alto según su proporción',
      (tester) async {
        await abrir(tester, [(800, 400)]);

        expect(alto(tester), _ancho / 2);
        expect(find.byTooltip('Imagen siguiente'), findsNothing);
        expect(find.byKey(const ValueKey('punto-carrusel-0')), findsNothing);
      },
    );

    testWidgets('una foto vertical muy alta respeta el tope', (tester) async {
      // en la app la lista scrollea; acá la pantalla tiene que entrar el tope
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await abrir(tester, [(400, 2000)]);

      expect(alto(tester), AppTheme.altoMaximoImagenNovedad);
    });

    testWidgets('el alto cambia con la proporción de cada foto al navegar', (
      tester,
    ) async {
      // 2:1, 1:1 y 4:1 → 200, 400 y 100 px de alto
      await abrir(tester, [(800, 400), (500, 500), (800, 200)]);
      expect(alto(tester), 200);

      await tester.tap(find.byTooltip('Imagen siguiente'));
      await tester.pumpAndSettle();
      expect(alto(tester), 400);

      await tester.tap(find.byKey(const ValueKey('punto-carrusel-2')));
      await tester.pumpAndSettle();
      expect(alto(tester), 100);

      // desde la última, «siguiente» vuelve a la primera
      await tester.tap(find.byTooltip('Imagen siguiente'));
      await tester.pumpAndSettle();
      expect(alto(tester), 200);

      // y desde la primera, «anterior» va a la última
      await tester.tap(find.byTooltip('Imagen anterior'));
      await tester.pumpAndSettle();
      expect(alto(tester), 100);
    });

    testWidgets('avanza solo cada 10 segundos', (tester) async {
      await abrir(tester, [(800, 400), (500, 500)]);

      await tester.pump(
        AppTheme.intervaloCarrusel - const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(alto(tester), 200);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(alto(tester), 400);

      await tester.pump(AppTheme.intervaloCarrusel);
      await tester.pumpAndSettle();
      expect(alto(tester), 200);
    });

    testWidgets('usar las flechas reinicia la cuenta del avance automático', (
      tester,
    ) async {
      await abrir(tester, [(800, 400), (500, 500), (800, 200)]);

      await tester.pump(const Duration(seconds: 6));
      await tester.tap(find.byTooltip('Imagen siguiente'));
      await tester.pumpAndSettle();
      expect(alto(tester), 400);

      // a los 10 s del inicio no avanza: la cuenta empezó de nuevo con la flecha
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(alto(tester), 400);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(alto(tester), 100);
    });

    testWidgets('no desborda en un celular angosto', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await abrir(tester, [(800, 400), (500, 500)]);

      expect(tester.takeException(), isNull);
    });
  });

  group('videos', () {
    testWidgets(
      'se reproduce solo, silenciado, y el carrusel espera a que termine',
      (tester) async {
        final video = _VideoFalso(proporcionVideo: 16 / 9);
        await abrir(tester, [(800, 400), video]);

        await tester.pump(AppTheme.intervaloCarrusel);
        await tester.pumpAndSettle();
        expect(video.reproduciendo, isTrue);
        expect(video.silenciado, isTrue);
        // el alto sigue la proporción del video
        expect(alto(tester), _ancho / (16 / 9));

        // aunque pase mucho más que el intervalo, no cambia mientras dura
        await tester.pump(const Duration(minutes: 1));
        await tester.pumpAndSettle();
        expect(alto(tester), _ancho / (16 / 9));

        video.terminar();
        await tester.pumpAndSettle();
        expect(alto(tester), _ancho / 2);
      },
    );

    testWidgets('al salir del video con las flechas, se pausa', (tester) async {
      final video = _VideoFalso();
      await abrir(tester, [video, (800, 400)]);
      expect(video.reproduciendo, isTrue);

      await tester.tap(find.byTooltip('Imagen siguiente'));
      await tester.pumpAndSettle();

      expect(video.reproduciendo, isFalse);
      expect(alto(tester), _ancho / 2);
    });

    testWidgets('si es el único archivo, vuelve a empezar al terminar', (
      tester,
    ) async {
      final video = _VideoFalso();
      await abrir(tester, [video]);
      expect(video.reproducciones, 1);

      video.terminar();
      await tester.pumpAndSettle();

      expect(video.reproducciones, 2);
      expect(video.reproduciendo, isTrue);
    });

    testWidgets('si no se puede reproducir, avanza como una foto', (
      tester,
    ) async {
      await abrir(tester, [_VideoFalso(falla: true), (800, 400)]);
      expect(find.text('No se pudo reproducir el video.'), findsOneWidget);

      await tester.pump(AppTheme.intervaloCarrusel);
      await tester.pumpAndSettle();

      expect(alto(tester), _ancho / 2);
    });

    testWidgets('se puede activar el sonido y pausar', (tester) async {
      final video = _VideoFalso();
      await abrir(tester, [video, (800, 400)]);

      await tester.tap(find.byTooltip('Activar sonido'));
      await tester.pump();
      expect(video.silenciado, isFalse);

      await tester.tap(find.byTooltip('Pausar video'));
      await tester.pump();
      expect(video.reproduciendo, isFalse);
      // pausado no avanza solo: espera a que lo reanuden o naveguen
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(alto(tester), _ancho);
    });
  });
}
