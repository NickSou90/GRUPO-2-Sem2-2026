import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

/// Lo que el carrusel necesita de un video. Existe para que los tests puedan
/// usar un video falso: el reproductor real depende de la plataforma.
abstract interface class ControladorVideo implements Listenable {
  bool get listo;
  bool get conError;

  /// Ancho / alto del video; válido cuando [listo].
  double get proporcion;
  bool get reproduciendo;
  bool get terminado;
  bool get silenciado;

  /// Carga el video y lo deja silenciado: los navegadores solo permiten la
  /// reproducción automática sin sonido.
  Future<void> inicializar();

  /// Reproduce; si ya había terminado, empieza de nuevo.
  Future<void> reproducir();
  Future<void> pausar();
  Future<void> silenciar(bool silenciar);
  Widget construirVista();
  void dispose();
}

/// Video servido por URL (Supabase Storage) con el paquete `video_player`.
class ControladorVideoRed extends ChangeNotifier implements ControladorVideo {
  ControladorVideoRed(String url)
    : _video = VideoPlayerController.networkUrl(Uri.parse(url)) {
    _video.addListener(notifyListeners);
  }

  final VideoPlayerController _video;
  bool _fallo = false;

  @override
  bool get listo => _video.value.isInitialized;

  @override
  bool get conError => _fallo || _video.value.hasError;

  @override
  double get proporcion => _video.value.aspectRatio;

  @override
  bool get reproduciendo => _video.value.isPlaying;

  @override
  bool get terminado => _video.value.isCompleted;

  @override
  bool get silenciado => _video.value.volume == 0;

  @override
  Future<void> inicializar() async {
    try {
      await _video.initialize();
      await _video.setVolume(0);
    } catch (_) {
      // formato no soportado, red caída o plataforma sin reproductor
      _fallo = true;
      notifyListeners();
    }
  }

  @override
  Future<void> reproducir() async {
    if (conError) return;
    if (terminado) await _video.seekTo(Duration.zero);
    await _video.play();
  }

  @override
  Future<void> pausar() async {
    if (listo) await _video.pause();
  }

  @override
  Future<void> silenciar(bool silenciar) => _video.setVolume(silenciar ? 0 : 1);

  @override
  Widget construirVista() => VideoPlayer(_video);

  @override
  void dispose() {
    _video.removeListener(notifyListeners);
    _video.dispose();
    super.dispose();
  }
}
