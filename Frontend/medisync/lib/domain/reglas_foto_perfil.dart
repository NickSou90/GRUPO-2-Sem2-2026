import 'dart:typed_data';
import '../l10n/idioma_app.dart';

/// Reglas de la foto de perfil, espejo de `ValidacionFotoPerfil` del backend.
///
/// Se validan en el cliente para rechazar al instante (sin subir 2 MB para
/// nada), pero el backend vuelve a validar todo: esto es solo una ayuda.
abstract final class ReglasFotoPerfil {
  /// Mismo límite que el bucket «perfiles» (2 MiB).
  static const tamanoMaximo = 2 * 1024 * 1024;

  /// Extensiones que ofrece el selector de archivos.
  static const extensionesPermitidas = ['jpg', 'jpeg', 'png', 'webp'];

  static String get textoFormatos => textosActuales.domFotoFormatos;

  static String get errorVacia => textosActuales.domFotoObligatoria;
  static String get errorTamano => textosActuales.domFotoPeso;
  static String get errorFormato => textosActuales.domFotoTipo;

  /// Error a mostrar por el tamaño, o `null` si es aceptable. Sirve para
  /// descartar un archivo grande antes de leer sus bytes.
  static String? validarTamano(int bytes) {
    if (bytes <= 0) return errorVacia;
    if (bytes > tamanoMaximo) return errorTamano;
    return null;
  }

  /// Tipo MIME real según la firma del contenido (no según la extensión):
  /// el backend exige que el Content-Type declarado coincida con él.
  /// `null` si no es JPG, PNG ni WEBP.
  static String? detectarTipo(Uint8List bytes) {
    bool empiezaCon(int desde, List<int> firma) {
      if (bytes.length < desde + firma.length) return false;
      for (var i = 0; i < firma.length; i++) {
        if (bytes[desde + i] != firma[i]) return false;
      }
      return true;
    }

    if (empiezaCon(0, const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
    if (empiezaCon(0, const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
      return 'image/png';
    }
    // RIFF....WEBP
    if (empiezaCon(0, const [0x52, 0x49, 0x46, 0x46]) &&
        empiezaCon(8, const [0x57, 0x45, 0x42, 0x50])) {
      return 'image/webp';
    }
    return null;
  }
}
