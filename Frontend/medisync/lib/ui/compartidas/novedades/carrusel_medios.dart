import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/anuncio.dart';
import '../../estilos/app_theme.dart';
import 'controlador_video.dart';
import '../../../l10n/idioma_app.dart';

/// Imágenes y videos de una novedad en modo carrusel (RF-06).
///
/// - Una foto se muestra durante [intervalo] y después pasa a la siguiente.
/// - Un video se reproduce solo (silenciado, como exigen los navegadores) y el
///   carrusel espera a que termine para avanzar. Si es el único archivo, se
///   repite. Si no se puede reproducir, se trata como una foto.
/// - Al usar las flechas, los puntos o deslizar, la cuenta vuelve a empezar.
/// - Con un solo archivo no muestra flechas ni puntos.
/// - El ancho es el de la tarjeta y el alto sigue la proporción del archivo
///   visible (sin recortarlo), con tope en [AppTheme.altoMaximoImagenNovedad].
class CarruselMedios extends StatefulWidget {
  const CarruselMedios({
    super.key,
    required this.medios,
    this.intervalo = AppTheme.intervaloCarrusel,
    this.proveedorImagen = _desdeLaRed,
    this.crearControladorVideo = ControladorVideoRed.new,
  });

  final List<MedioAnuncio> medios;
  final Duration intervalo;

  /// De dónde sale cada foto; por defecto, de la red. Los tests usan
  /// imágenes en memoria de tamaño conocido.
  final ImageProvider Function(String url) proveedorImagen;

  /// Cómo se reproduce cada video; los tests usan un video falso.
  final ControladorVideo Function(String url) crearControladorVideo;

  static ImageProvider _desdeLaRed(String url) => NetworkImage(url);

  @override
  State<CarruselMedios> createState() => _CarruselMediosState();
}

class _CarruselMediosState extends State<CarruselMedios> {
  final _paginas = PageController();
  Timer? _temporizador;
  int _actual = 0;

  /// Proporción (ancho / alto) de cada foto o video ya cargado, por URL.
  final _proporciones = <String, double>{};
  final _escuchas = <String, (ImageStream, ImageStreamListener)>{};

  /// Videos que no se pudieron reproducir: avanzan por tiempo, como una foto.
  final _videosConError = <String>{};

  int get _cantidad => widget.medios.length;

  /// Si el archivo visible es un video que marca el ritmo del carrusel.
  bool get _esperandoVideo {
    final medio = widget.medios[_actual];
    return medio.esVideo && !_videosConError.contains(medio.url);
  }

  @override
  void initState() {
    super.initState();
    _programarAvance();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _medirFotos();
  }

  @override
  void didUpdateWidget(CarruselMedios anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.medios == widget.medios) return;
    // al editar la novedad pueden quedar menos archivos que la página actual
    if (_actual >= _cantidad) {
      _actual = 0;
      if (_paginas.hasClients) _paginas.jumpToPage(0);
    }
    _medirFotos();
    _programarAvance();
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    for (final (flujo, escucha) in _escuchas.values) {
      flujo.removeListener(escucha);
    }
    _paginas.dispose();
    super.dispose();
  }

  /// Pide cada foto (la misma descarga que usa la [Image] del carrusel) para
  /// conocer su tamaño real y ajustar el alto del carrusel.
  void _medirFotos() {
    final configuracion = createLocalImageConfiguration(context);
    for (final medio in widget.medios) {
      final url = medio.url;
      if (medio.esVideo ||
          _proporciones.containsKey(url) ||
          _escuchas.containsKey(url)) {
        continue;
      }
      final flujo = widget.proveedorImagen(url).resolve(configuracion);
      late final ImageStreamListener escucha;
      void dejarDeEscuchar() {
        flujo.removeListener(escucha);
        _escuchas.remove(url);
      }

      escucha = ImageStreamListener((info, _) {
        dejarDeEscuchar();
        final ancho = info.image.width;
        final alto = info.image.height;
        if (!mounted || ancho <= 0 || alto <= 0) return;
        setState(() => _proporciones[url] = ancho / alto);
      }, onError: (_, _) => dejarDeEscuchar());
      _escuchas[url] = (flujo, escucha);
      flujo.addListener(escucha);
    }
  }

  /// Programa el paso a la siguiente foto. Con un video visible no hay cuenta:
  /// avanza cuando el video avisa que terminó.
  void _programarAvance() {
    _temporizador?.cancel();
    if (_cantidad < 2 || _esperandoVideo) return;
    _temporizador = Timer(widget.intervalo, () => _irA(_actual + 1));
  }

  void _irA(int indice, {bool manual = false}) {
    if (!_paginas.hasClients || _cantidad == 0) return;
    _paginas.animateToPage(
      indice % _cantidad,
      duration: AppTheme.duracionTransicionCarrusel,
      curve: Curves.easeInOut,
    );
    if (manual) _programarAvance();
  }

  void _alTerminarVideo() => _irA(_actual + 1);

  void _alFallarVideo(String url) {
    if (!mounted || !_videosConError.add(url)) return;
    setState(() {});
    if (widget.medios[_actual].url == url) _programarAvance();
  }

  void _alConocerProporcion(String url, double proporcion) {
    if (!mounted || proporcion <= 0 || _proporciones[url] == proporcion) {
      return;
    }
    setState(() => _proporciones[url] = proporcion);
  }

  double _altoPara(double ancho) {
    final medio = widget.medios[_actual];
    final proporcion =
        _proporciones[medio.url] ?? AppTheme.proporcionMedioNovedad;
    final alto = ancho / proporcion;
    return alto > AppTheme.altoMaximoImagenNovedad
        ? AppTheme.altoMaximoImagenNovedad
        : alto;
  }

  Widget _medio(int indice) {
    final medio = widget.medios[indice];
    if (medio.esVideo) {
      return _ReproductorVideo(
        key: ValueKey('video-${medio.url}'),
        url: medio.url,
        activo: indice == _actual,
        repetir: _cantidad == 1,
        crearControlador: widget.crearControladorVideo,
        onProporcion: (proporcion) =>
            _alConocerProporcion(medio.url, proporcion),
        onTerminado: _alTerminarVideo,
        onError: () => _alFallarVideo(medio.url),
      );
    }
    return Image(
      image: widget.proveedorImagen(medio.url),
      width: double.infinity,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => Center(
        child: Text(
          context.textos.carruselImagenFallo,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_cantidad == 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) => AnimatedContainer(
            duration: AppTheme.duracionTransicionCarrusel,
            curve: Curves.easeInOut,
            height: _altoPara(constraints.maxWidth),
            decoration: BoxDecoration(
              color: AppTheme.paleta(context).fondoControl,
              borderRadius: BorderRadius.circular(AppTheme.radio),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                PageView.builder(
                  controller: _paginas,
                  itemCount: _cantidad,
                  onPageChanged: (indice) {
                    setState(() => _actual = indice);
                    // deslizar a mano también reinicia la cuenta
                    _programarAvance();
                  },
                  itemBuilder: (context, indice) => Semantics(
                    label: context.textos.carruselArchivoDe(
                      indice + 1,
                      _cantidad,
                    ),
                    child: _medio(indice),
                  ),
                ),
                if (_cantidad > 1) ...[
                  _Flecha(
                    alineacion: Alignment.centerLeft,
                    tooltip: context.textos.carruselAnterior,
                    icono: Icons.chevron_left,
                    onPressed: () => _irA(_actual - 1, manual: true),
                  ),
                  _Flecha(
                    alineacion: Alignment.centerRight,
                    tooltip: context.textos.carruselSiguiente,
                    icono: Icons.chevron_right,
                    onPressed: () => _irA(_actual + 1, manual: true),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (_cantidad > 1) ...[
          const SizedBox(height: AppTheme.espacioSm),
          _Puntos(
            cantidad: _cantidad,
            actual: _actual,
            onSeleccionar: (indice) => _irA(indice, manual: true),
          ),
        ],
      ],
    );
  }
}

/// Un video del carrusel: se reproduce mientras está [activo] y se pausa
/// cuando el carrusel pasa a otro archivo.
class _ReproductorVideo extends StatefulWidget {
  const _ReproductorVideo({
    super.key,
    required this.url,
    required this.activo,
    required this.repetir,
    required this.crearControlador,
    required this.onProporcion,
    required this.onTerminado,
    required this.onError,
  });

  final String url;
  final bool activo;

  /// Si al terminar vuelve a empezar en lugar de avisar [onTerminado].
  final bool repetir;
  final ControladorVideo Function(String url) crearControlador;
  final ValueChanged<double> onProporcion;
  final VoidCallback onTerminado;
  final VoidCallback onError;

  @override
  State<_ReproductorVideo> createState() => _ReproductorVideoState();
}

class _ReproductorVideoState extends State<_ReproductorVideo> {
  late final ControladorVideo _video = widget.crearControlador(widget.url);
  bool _avisoFin = false;
  bool _avisoError = false;
  bool _avisoProporcion = false;

  @override
  void initState() {
    super.initState();
    _video.addListener(_alCambiar);
    _despuesDelCuadro(_cargar);
  }

  /// Los avisos del video redibujan el carrusel, y eso no puede pasar en
  /// medio de un build: las órdenes al video se dan al terminar el cuadro.
  void _despuesDelCuadro(Future<void> Function() accion) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(accion());
    });
  }

  Future<void> _cargar() async {
    await _video.inicializar();
    if (mounted && widget.activo) await _video.reproducir();
  }

  @override
  void didUpdateWidget(_ReproductorVideo anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.activo == widget.activo) return;
    _despuesDelCuadro(() async {
      if (!_video.listo) return;
      // vale el estado de ese momento, por si cambió otra vez en el medio
      if (widget.activo) {
        await _video.reproducir();
      } else {
        await _video.pausar();
      }
    });
  }

  @override
  void dispose() {
    _video.removeListener(_alCambiar);
    _video.dispose();
    super.dispose();
  }

  void _alCambiar() {
    if (!mounted) return;
    if (_video.conError && !_avisoError) {
      _avisoError = true;
      widget.onError();
    }
    if (_video.listo && !_avisoProporcion) {
      _avisoProporcion = true;
      widget.onProporcion(_video.proporcion);
    }
    // el aviso de fin se rearma recién cuando el video deja de estar
    // terminado (al volver a empezar), así no se dispara dos veces
    if (!_video.terminado) {
      _avisoFin = false;
    } else if (widget.activo && !_avisoFin) {
      _avisoFin = true;
      if (widget.repetir) {
        unawaited(_video.reproducir());
      } else {
        widget.onTerminado();
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_video.conError) {
      return _AvisoVideo(
        icono: Icons.videocam_off_outlined,
        texto: context.textos.carruselVideoFallo,
      );
    }
    if (!_video.listo) {
      return const Center(child: CircularProgressIndicator());
    }
    return Stack(
      children: [
        Center(
          child: AspectRatio(
            aspectRatio: _video.proporcion,
            child: GestureDetector(
              onTap: () =>
                  _video.reproduciendo ? _video.pausar() : _video.reproducir(),
              child: _video.construirVista(),
            ),
          ),
        ),
        Positioned(
          right: AppTheme.espacioSm,
          bottom: AppTheme.espacioSm,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BotonVideo(
                tooltip: _video.reproduciendo
                    ? context.textos.carruselPausar
                    : context.textos.carruselReproducir,
                icono: _video.reproduciendo ? Icons.pause : Icons.play_arrow,
                onPressed: () => _video.reproduciendo
                    ? _video.pausar()
                    : _video.reproducir(),
              ),
              const SizedBox(width: AppTheme.espacioXs),
              _BotonVideo(
                tooltip: _video.silenciado
                    ? context.textos.carruselActivarSonido
                    : context.textos.carruselSilenciar,
                icono: _video.silenciado ? Icons.volume_off : Icons.volume_up,
                onPressed: () => _video.silenciar(!_video.silenciado),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BotonVideo extends StatelessWidget {
  const _BotonVideo({
    required this.tooltip,
    required this.icono,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icono;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: AppTheme.fondoFlechaCarrusel,
      foregroundColor: AppTheme.texto,
    ),
    icon: Icon(icono),
  );
}

class _Flecha extends StatelessWidget {
  const _Flecha({
    required this.alineacion,
    required this.tooltip,
    required this.icono,
    required this.onPressed,
  });

  final Alignment alineacion;
  final String tooltip;
  final IconData icono;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alineacion,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.espacioSm),
      child: IconButton.filled(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: AppTheme.fondoFlechaCarrusel,
          foregroundColor: AppTheme.texto,
        ),
        icon: Icon(icono),
      ),
    ),
  );
}

class _Puntos extends StatelessWidget {
  const _Puntos({
    required this.cantidad,
    required this.actual,
    required this.onSeleccionar,
  });

  final int cantidad;
  final int actual;
  final ValueChanged<int> onSeleccionar;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    children: [
      for (var indice = 0; indice < cantidad; indice++)
        Semantics(
          button: true,
          selected: indice == actual,
          label: context.textos.carruselIrAArchivo(indice + 1),
          child: InkWell(
            key: ValueKey('punto-carrusel-$indice'),
            customBorder: const CircleBorder(),
            onTap: () => onSeleccionar(indice),
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.espacioXs),
              child: AnimatedContainer(
                duration: AppTheme.duracionTransicionCarrusel,
                width: AppTheme.ladoPuntoCarrusel,
                height: AppTheme.ladoPuntoCarrusel,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  // Acento del tema: azul en la app, teal en la parte
                  // pública.
                  color: indice == actual
                      ? Theme.of(context).colorScheme.primary
                      : AppTheme.bordeBotonSecundario,
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _AvisoVideo extends StatelessWidget {
  const _AvisoVideo({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 48, color: AppTheme.paleta(context).textoSecundario),
        const SizedBox(height: AppTheme.espacioXs),
        Text(
          texto,
          style: AppTheme.textoAyudaCampo,
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
