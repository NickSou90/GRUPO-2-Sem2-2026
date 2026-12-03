import '../../../l10n/idioma_app.dart';

/// Reglas de los archivos de una novedad (RF-19). Son las mismas que valida
/// el backend (CarteleraService y spring.servlet.multipart.*): se comprueban
/// acá para avisar antes de subir, no en lugar del servidor.
abstract final class ReglasArchivosNovedad {
  /// Imágenes y videos sumados, contando los que la novedad ya tiene.
  static const cantidadMaxima = 5;
  static const tamanoMaximoImagen = 5 * 1024 * 1024;
  static const tamanoMaximoVideo = 50 * 1024 * 1024;

  /// Tope del envío completo (max-request-size = 100 MB), con margen para
  /// los campos de texto y los encabezados multipart.
  static const tamanoMaximoEnvio = 99 * 1024 * 1024;

  static const extensionesImagen = {'jpg', 'jpeg', 'png', 'webp'};
  static const extensionesVideo = {'mp4', 'webm'};
  static final extensionesPermitidas = {
    ...extensionesImagen,
    ...extensionesVideo,
  };

  static String get ayuda => textosActuales.funReglasArchivos(cantidadMaxima);

  static String? _extension(String nombreArchivo) {
    final punto = nombreArchivo.lastIndexOf('.');
    return punto < 0 ? null : nombreArchivo.substring(punto + 1).toLowerCase();
  }

  static bool esVideo(String nombreArchivo) =>
      extensionesVideo.contains(_extension(nombreArchivo));

  /// Valida un archivo suelto. Devuelve el mensaje de error, o `null` si es válido.
  static String? validarArchivo(String nombreArchivo, int tamano) {
    final extension = _extension(nombreArchivo);
    if (extension == null || !extensionesPermitidas.contains(extension)) {
      return textosActuales.funFormatosArchivos;
    }
    if (extensionesVideo.contains(extension)) {
      return tamano > tamanoMaximoVideo
          ? textosActuales.funVideoMaximo
          : null;
    }
    return tamano > tamanoMaximoImagen
        ? textosActuales.funImagenMaximo
        : null;
  }

  /// Valida una tanda de archivos nuevos frente a lo que ya hay.
  ///
  /// [cantidadActual] cuenta los archivos que la novedad conserva más los
  /// nuevos ya agregados; [bytesNuevosActuales] lo que pesan esos nuevos (los
  /// ya publicados no se vuelven a enviar).
  static String? validarTanda({
    required List<({String nombreArchivo, int tamano})> archivos,
    required int cantidadActual,
    required int bytesNuevosActuales,
  }) {
    if (cantidadActual + archivos.length > cantidadMaxima) {
      return textosActuales.funMaximoArchivos(cantidadMaxima);
    }
    var bytes = bytesNuevosActuales;
    for (final archivo in archivos) {
      final error = validarArchivo(archivo.nombreArchivo, archivo.tamano);
      if (error != null) return error;
      bytes += archivo.tamano;
    }
    if (bytes > tamanoMaximoEnvio) {
      return textosActuales.funMaximoTotal;
    }
    return null;
  }
}
